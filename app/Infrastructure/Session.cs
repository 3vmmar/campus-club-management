// Server-side sessions kept in memory. The browser only holds a random,
// signed session id in an HttpOnly, SameSite=Strict cookie. The id is
// replaced at every login (protection against session fixation).
using System.Collections.Concurrent;
using System.Security.Cryptography;
using System.Text;

namespace CampusClub.Infrastructure;

public sealed record SessionUser(long Id, string Username, string Type)
{
    public string Name { get; set; } = "";
    public bool MustChangePassword { get; set; }
}

public sealed record FlashMessage(string Type, string Text);

public sealed class SessionData
{
    public string Id { get; init; } = SessionStore.NewId();
    public SessionUser? User { get; set; }
    public List<FlashMessage> Flash { get; set; } = [];
    public Dictionary<string, string>? FormData { get; set; }
    public DateTime LastSeen { get; set; } = DateTime.UtcNow;
    public bool IsEmpty => User == null && Flash.Count == 0 && FormData == null;
}

public sealed class SessionStore
{
    public const string CookieName = "campusclub.sid";
    public static readonly TimeSpan Lifetime = TimeSpan.FromHours(4);

    private readonly ConcurrentDictionary<string, SessionData> _sessions = new();
    private readonly byte[] _key;

    public SessionStore(string? secret) =>
        _key = string.IsNullOrEmpty(secret) ? RandomNumberGenerator.GetBytes(32) : Encoding.UTF8.GetBytes(secret);

    public static string NewId() => Convert.ToHexString(RandomNumberGenerator.GetBytes(24)).ToLowerInvariant();

    private string Sign(string id) =>
        id + "." + Convert.ToBase64String(HMACSHA256.HashData(_key, Encoding.ASCII.GetBytes(id))).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    private string? Unsign(string? cookie)
    {
        if (string.IsNullOrEmpty(cookie)) return null;
        var dot = cookie.IndexOf('.');
        if (dot <= 0) return null;
        var id = cookie[..dot];
        return CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(Sign(id)), Encoding.ASCII.GetBytes(cookie)) ? id : null;
    }

    public SessionData Load(HttpContext ctx)
    {
        var id = Unsign(ctx.Request.Cookies[CookieName]);
        if (id != null && _sessions.TryGetValue(id, out var s))
        {
            if (DateTime.UtcNow - s.LastSeen < Lifetime) { s.LastSeen = DateTime.UtcNow; return s; }
            _sessions.TryRemove(id, out _);
        }
        return new SessionData();
    }

    /// <summary>Stores a session that has data and sends its cookie when the session is new.</summary>
    public void Save(HttpContext ctx, SessionData s)
    {
        if (s.IsEmpty && !_sessions.ContainsKey(s.Id)) return;
        if (_sessions.TryAdd(s.Id, s))
        {
            ctx.Response.Cookies.Append(CookieName, Sign(s.Id), new CookieOptions
            {
                HttpOnly = true,
                SameSite = SameSiteMode.Strict,
                Path = "/",
                MaxAge = Lifetime,
            });
        }
    }

    public void Destroy(SessionData s) => _sessions.TryRemove(s.Id, out _);

    /// <summary>Removes sessions that were not used for longer than the lifetime.</summary>
    public void Sweep()
    {
        foreach (var (id, s) in _sessions)
            if (DateTime.UtcNow - s.LastSeen >= Lifetime) _sessions.TryRemove(id, out _);
    }
}

/// <summary>Request-scoped access to the session.</summary>
public static class SessionExtensions
{
    private const string Key = "session";

    public static SessionData Session(this HttpContext ctx) => (SessionData)ctx.Items[Key]!;

    public static void SetSession(this HttpContext ctx, SessionData s) => ctx.Items[Key] = s;

    /// <summary>Starts a new, empty session with a new id (used at login).</summary>
    public static SessionData Regenerate(this HttpContext ctx)
    {
        var store = ctx.RequestServices.GetRequiredService<SessionStore>();
        store.Destroy(ctx.Session());
        var fresh = new SessionData();
        ctx.SetSession(fresh);
        return fresh;
    }

    /// <summary>Ends the session (used at logout).</summary>
    public static void DestroySession(this HttpContext ctx)
    {
        ctx.RequestServices.GetRequiredService<SessionStore>().Destroy(ctx.Session());
        ctx.SetSession(new SessionData());
    }

    public static void Flash(this HttpContext ctx, string type, string text) => ctx.Session().Flash.Add(new FlashMessage(type, text));
}
