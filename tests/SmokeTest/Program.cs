/*
 * End-to-end smoke test: logs in as every user type, opens every page and
 * runs the main workflows through HTTP, the same way a browser does.
 * Usage:  dotnet run --project tests/SmokeTest -- http://localhost:3000
 * Run it on a FRESH database (it creates and changes data).
 */
using System.Text.RegularExpressions;

var Base = args.Length > 0 ? args[0].TrimEnd('/') : "http://localhost:3000";
const string Pass = "Club@2026";
int failures = 0, checks = 0;

void Check(string label, bool cond, string extra = "")
{
    checks++;
    if (cond) Console.WriteLine($"  ok   {label}");
    else { failures++; Console.WriteLine($"  FAIL {label} {extra}"); }
}

string FlashOf(string html) => string.Join(" | ",
    Regex.Matches(html, "<div class=\"flash (ok|error)\">([^<]*)</div>").Select(m => $"{m.Groups[1].Value}: {m.Groups[2].Value}"));

long? IdFrom(string text, string pattern) { var m = Regex.Match(text, pattern); return m.Success ? long.Parse(m.Groups[1].Value) : null; }

string Future(int days, int hour)
{
    var d = DateTime.Now.AddDays(days);
    return $"{d:yyyy-MM-dd}T{hour:00}:00";
}

async Task<Res> Page(Client c, string path, string? mustContain = null)
{
    var r = await c.Get(path);
    Check($"GET {path}", r.Status == 200 && !r.Text.Contains("Something went wrong") && (mustContain == null || r.Text.Contains(mustContain)), $"(status {r.Status})");
    return r;
}

async Task<Client> Login(string user, string pass = Pass)
{
    var c = new Client(Base);
    await c.Get("/login");
    var r = await c.Post("/login", new() { ["username"] = user, ["password"] = pass });
    Check($"login {user}", !r.Path.StartsWith("/login"), FlashOf(r.Text));
    return c;
}

try
{
    Console.WriteLine("== Bootstrap admin: forced password change");
    var a0 = new Client(Base); await a0.Get("/login");
    var r = await a0.Post("/login", new() { ["username"] = "admin", ["password"] = "Admin@2026" });
    Check("bootstrap admin is sent to change password", r.Path == "/account/password");
    r = await a0.Get("/admin");
    Check("other pages blocked until password changed", r.Path == "/account/password");
    r = await a0.Post("/account/password", new() { ["currentPassword"] = "Admin@2026", ["newPassword"] = "NewAdmin2026", ["newPassword2"] = "NewAdmin2026" });
    Check("password changed", FlashOf(r.Text).Contains("password was changed"), FlashOf(r.Text));
    await a0.Post("/logout"); a0 = await Login("admin", "NewAdmin2026");

    Console.WriteLine("== Wrong password and unauthorised access");
    var anon = new Client(Base);
    r = await anon.Post("/login", new() { ["username"] = "mona.hassan", ["password"] = "wrong" });
    Check("wrong password rejected", FlashOf(r.Text).Contains("Wrong username or password"));
    r = await anon.Get("/admin");
    Check("anonymous redirected to login", r.Path == "/login");

    Console.WriteLine("== Student sign-up");
    var s0 = new Client(Base);
    Dictionary<string, string> SignUp(string last, string user, string email, string number, string pw) => new()
    {
        ["firstName"] = "Test", ["lastName"] = last, ["username"] = user, ["email"] = email, ["studentNumber"] = number,
        ["major"] = "Physics of Universe", ["academicYear"] = "1", ["password"] = pw, ["password2"] = pw,
    };
    r = await s0.Post("/signup", SignUp("Student", "test.student", "test.student@example.edu", "202609999", "short"));
    Check("weak password rejected", FlashOf(r.Text).Contains("Password must be at least 8"));
    r = await s0.Post("/signup", SignUp("Student", "test.student", "test.student@example.edu", "202609999", "Student2026"));
    Check("sign-up works", FlashOf(r.Text).Contains("account was created"), FlashOf(r.Text));
    r = await s0.Post("/signup", SignUp("Again", "test.student", "x@example.edu", "202609998", "Student2026"));
    Check("duplicate username rejected", FlashOf(r.Text).Contains("username is already taken"), FlashOf(r.Text));
    var newStudent = await Login("test.student", "Student2026");

    Console.WriteLine("== Admin pages");
    var admin = await Login("mona.hassan");
    foreach (var p in new[] { "/admin", "/admin/clubs", "/admin/clubs?status=Pending", "/admin/clubs/1", "/admin/clubs/14", "/admin/budgets", "/admin/venues", "/admin/venues/new", "/admin/venues/1/edit",
        "/admin/bookings", "/admin/users", "/admin/users?type=Advisor", "/admin/users/new?type=Admin", "/admin/users/new?type=Advisor", "/admin/announcements", "/admin/reports", "/announcements", "/account", "/account/password", "/events/1" })
        await Page(admin, p);
    r = await admin.Get("/student");
    Check("admin cannot open student pages", r.Status == 403);

    Console.WriteLine("== Admin workflows");
    r = await admin.Post("/admin/users/new", new() { ["type"] = "Advisor", ["firstName"] = "Rania", ["lastName"] = "Fahmy", ["username"] = "dr.rania.fahmy", ["email"] = "dr.rania.fahmy@example.edu", ["staffNumber"] = "FAC-2001", ["title"] = "Assistant Professor", ["department"] = "Arts", ["password"] = "Temp2026x" });
    Check("create advisor", FlashOf(r.Text).Contains("was created"), FlashOf(r.Text));
    r = await admin.Post("/admin/users/new", new() { ["type"] = "Admin", ["firstName"] = "Hany", ["lastName"] = "Saber", ["username"] = "hany.saber", ["email"] = "hany.saber@example.edu", ["position"] = "Officer", ["password"] = "Temp2026x" });
    Check("admin creates admin", FlashOf(r.Text).Contains("was created"), FlashOf(r.Text));
    var newAdv = new Client(Base); await newAdv.Post("/login", new() { ["username"] = "dr.rania.fahmy", ["password"] = "Temp2026x" });
    r = await newAdv.Get("/advisor"); Check("new advisor must change password first", r.Path == "/account/password");
    r = await admin.Post("/admin/clubs/14/decide", new() { ["decision"] = "approve" });
    Check("approve club request", FlashOf(r.Text).Contains("The club is active"), FlashOf(r.Text));
    r = await admin.Post("/admin/clubs/16/decide", new() { ["decision"] = "approve" });
    Check("cannot decide twice", FlashOf(r.Text).Contains("already decided"), FlashOf(r.Text));
    r = await admin.Post("/admin/clubs/14/advisor", new() { ["advisorId"] = "5" });
    Check("assign advisor", FlashOf(r.Text).Contains("advisor was assigned"), FlashOf(r.Text));
    r = await admin.Post("/admin/budgets", new() { ["clubId"] = "14", ["fy"] = "2026", ["amount"] = "7000", ["notes"] = "First allocation" });
    Check("allocate budget", FlashOf(r.Text).Contains("budget was saved"), FlashOf(r.Text));
    r = await admin.Post("/admin/budgets", new() { ["clubId"] = "1", ["fy"] = "2026", ["amount"] = "10", ["notes"] = "too low" });
    Check("budget cannot drop below approved spending (trigger)", FlashOf(r.Text).Contains("cannot be lower"), FlashOf(r.Text));
    r = await admin.Post("/admin/budgets", new() { ["clubId"] = "1", ["fy"] = "2026", ["amount"] = "abc" });
    Check("invalid amount rejected", FlashOf(r.Text).Contains("must be an amount"), FlashOf(r.Text));
    r = await admin.Post("/admin/venues/new", new() { ["name"] = "Innovation Studio", ["venueType"] = "Lab", ["building"] = "Library", ["roomNumber"] = "L-3", ["capacity"] = "45", ["facilities"] = "Projector", ["otherFacilities"] = "3D Printer, Laser Cutter" });
    Check("add venue with facilities", FlashOf(r.Text).Contains("venue was added"), FlashOf(r.Text));
    r = await admin.Post("/admin/announcements", new() { ["audience"] = "AllStudents", ["title"] = "Smoke test notice", ["body"] = "Published by the automated test." });
    Check("publish announcement", FlashOf(r.Text).Contains("was published"), FlashOf(r.Text));
    r = await admin.Post("/admin/users/4/status", new() { ["status"] = "Inactive" });
    Check("deactivate account", FlashOf(r.Text).Contains("now inactive"), FlashOf(r.Text));
    r = await new Client(Base).Post("/login", new() { ["username"] = "dr.ahmed.samir", ["password"] = Pass });
    Check("deactivated user cannot log in", FlashOf(r.Text).Contains("deactivated"), FlashOf(r.Text));
    r = await admin.Post("/admin/users/4/status", new() { ["status"] = "Active" });
    Check("reactivate account", FlashOf(r.Text).Contains("now active"), FlashOf(r.Text));

    Console.WriteLine("== Club leader");
    var leader = await Login("lina.sherif");
    r = await leader.Get("/student");
    var clubId = r.Text.Contains("href=\"/leader/1\"") ? 1 : 0; // Robotics & AI Club, where she is President
    Check("leader menu shown", clubId != 0);
    var L = $"/leader/{clubId}";
    foreach (var p in new[] { L, $"{L}/members", $"{L}/events", $"{L}/events/new", $"{L}/expenses", $"{L}/announcements", $"{L}/reports", $"{L}/profile" }) await Page(leader, p);
    r = await leader.Get("/leader/2"); Check("leader cannot manage another club", r.Status == 403 || clubId == 2);
    r = await leader.Post($"{L}/events/new", new() { ["title"] = "Smoke Test Workshop", ["category"] = "Workshop", ["description"] = "Created by the test.", ["start"] = Future(10, 14), ["end"] = Future(10, 16), ["capacity"] = "20", ["expected"] = "15" });
    Check("propose event", FlashOf(r.Text).Contains("proposal was sent"), FlashOf(r.Text));
    var evId = IdFrom(r.Path, @"events/(\d+)");
    r = await leader.Post($"{L}/events/new", new() { ["title"] = "Bad", ["category"] = "Workshop", ["start"] = Future(10, 16), ["end"] = Future(10, 14), ["capacity"] = "0" });
    Check("invalid event rejected", FlashOf(r.Text).Contains("end after it starts"), FlashOf(r.Text));
    r = await leader.Get($"{L}/events/{evId}");
    var venueOpt = IdFrom(r.Text, "<option value=\"(\\d+)\">Classroom S-101") ?? IdFrom(r.Text, "<option value=\"(\\d+)\">[^<]*seats(?![^<]*BUSY)");
    r = await leader.Post($"{L}/events/{evId}/book", new() { ["venueId"] = $"{venueOpt}", ["start"] = Future(10, 13), ["end"] = Future(10, 17) });
    Check("request venue", FlashOf(r.Text).Contains("Venue requested"), FlashOf(r.Text));
    r = await leader.Post($"{L}/events/{evId}/expense", new() { ["amount"] = "600", ["category"] = "Printing", ["description"] = "Handouts for participants" });
    Check("submit expense", FlashOf(r.Text).Contains("expense request was sent"), FlashOf(r.Text));
    r = await leader.Post($"{L}/announcements", new() { ["title"] = "Smoke test meeting", ["body"] = "Meeting on Thursday." });
    Check("club announcement", FlashOf(r.Text).Contains("published to all club members"), FlashOf(r.Text));
    r = await leader.Post($"{L}/profile", new() { ["description"] = "Updated by the automated test to check the profile form.", ["category"] = "Technical", ["meetingSchedule"] = "Mondays 17:00", ["contactEmail"] = "club@example.edu" });
    Check("update club profile", FlashOf(r.Text).Contains("profile was updated"), FlashOf(r.Text));
    r = await leader.Get($"{L}/members");
    var pendingSid = IdFrom(r.Text, @"members/(\d+)/decide");
    if (pendingSid != null)
    {
        r = await leader.Post($"{L}/members/{pendingSid}/decide", new() { ["decision"] = "accept" });
        Check("accept application", FlashOf(r.Text).Contains("now a member"), FlashOf(r.Text));
    }
    r = await leader.Get($"{L}/members");
    var memberSid = r.Text.Split("<tr>").Where(row => row.Contains("value=\"Member\" selected")).Select(row => IdFrom(row, @"members/(\d+)/role")).FirstOrDefault(x => x != null);
    r = await leader.Post($"{L}/members/{memberSid}/role", new() { ["role"] = "President" });
    Check("second President blocked (unique index)", FlashOf(r.Text).Contains("already has an active President"), FlashOf(r.Text));
    r = await leader.Post($"{L}/members/{memberSid}/role", new() { ["role"] = "Secretary" });
    Check("assign board role", FlashOf(r.Text).Contains("role was updated"), FlashOf(r.Text));
    r = await leader.Post($"{L}/members/37/role", new() { ["role"] = "Secretary" });
    Check("President cannot step down without a successor", FlashOf(r.Text).Contains("Assign another President"), FlashOf(r.Text));

    Console.WriteLine("== Faculty advisor");
    var adv = await Login("dr.ahmed.samir");
    foreach (var p in new[] { "/advisor", "/advisor/events", "/advisor/expenses", "/advisor/reports", "/advisor/clubs/1", "/announcements" }) await Page(adv, p);
    r = await adv.Get("/advisor/clubs/2"); Check("advisor blocked from a club they do not supervise", r.Status == 403);
    r = await adv.Post($"/advisor/events/{evId}/decide", new() { ["decision"] = "reject", ["comment"] = "" });
    Check("reject needs a comment", FlashOf(r.Text).Contains("Comment is required"), FlashOf(r.Text));
    r = await adv.Post($"/advisor/events/{evId}/decide", new() { ["decision"] = "approve", ["comment"] = "Looks good." });
    Check("approve event", FlashOf(r.Text).Contains("approved"), FlashOf(r.Text));
    r = await adv.Get("/advisor/expenses");
    var expId = IdFrom(r.Text, @"expenses/(\d+)/decide");
    r = await adv.Post($"/advisor/expenses/{expId}/decide", new() { ["decision"] = "approve", ["justification"] = "Reasonable." });
    Check("approve expense", FlashOf(r.Text).Contains("approved"), FlashOf(r.Text));
    r = await adv.Post("/advisor/clubs/1/notes", new() { ["noteType"] = "Remark", ["content"] = "Remark written by the automated test." });
    Check("write advisor note", FlashOf(r.Text).Contains("note was saved"), FlashOf(r.Text));
    r = await adv.Post("/advisor/clubs/2/notes", new() { ["noteType"] = "Note", ["content"] = "Should not be allowed." });
    Check("note for another club blocked (trigger)", FlashOf(r.Text).Contains("Only the current advisor"), FlashOf(r.Text));

    Console.WriteLine("== Admin confirms the booking");
    r = await admin.Get("/admin/bookings");
    var bookingId = IdFrom(r.Text, @"bookings/(\d+)/decide");
    var mine = Regex.Matches(r.Text, "events/(\\d+)\">[^<]*</a>[\\s\\S]*?bookings/(\\d+)/decide")
        .Select(m => (Ev: long.Parse(m.Groups[1].Value), Bk: long.Parse(m.Groups[2].Value)))
        .Where(x => x.Ev == evId).Select(x => (long?)x.Bk).FirstOrDefault() ?? bookingId;
    r = await admin.Post($"/admin/bookings/{mine}/decide", new() { ["decision"] = "reject" });
    Check("reject without reason blocked", FlashOf(r.Text).Contains("give a reason"), FlashOf(r.Text));
    r = await admin.Post($"/admin/bookings/{mine}/decide", new() { ["decision"] = "confirm", ["note"] = "OK" });
    Check("confirm booking", FlashOf(r.Text).Contains("booking was confirmed") || FlashOf(r.Text).Contains("Venue time conflict"), FlashOf(r.Text));

    Console.WriteLine("== Student");
    var st = await Login("mariam.fawzy");
    foreach (var p in new[] { "/student", "/clubs", "/clubs?q=chess&sort=activity", "/clubs/1", "/clubs/request", "/events", "/events?category=Workshop", "/me/activity", "/announcements", "/account" }) await Page(st, p);
    r = await st.Get("/leader/1"); Check("student without board role cannot open leader pages", r.Status == 403);
    r = await st.Post($"/events/{evId}/register");
    Check("register for event", FlashOf(r.Text).Contains("You are registered"), FlashOf(r.Text));
    r = await st.Post($"/events/{evId}/register");
    Check("double registration blocked", FlashOf(r.Text).Contains("already registered"), FlashOf(r.Text));
    r = await st.Post($"/events/{evId}/cancel");
    Check("cancel registration", FlashOf(r.Text).Contains("cancelled"), FlashOf(r.Text));
    r = await st.Post($"/events/{evId}/register");
    Check("register again", FlashOf(r.Text).Contains("You are registered"), FlashOf(r.Text));
    r = await newStudent.Get("/events");
    var fullId = IdFrom(r.Text, "events/(\\d+)\">[^<]*</a>[\\s\\S]{0,400}?>Full<");
    if (fullId != null)
    {
        r = await newStudent.Post($"/events/{fullId}/register");
        Check("full event blocked (capacity trigger)", FlashOf(r.Text).Contains("capacity has been reached"), FlashOf(r.Text));
    }
    r = await st.Get("/student");
    var rateId = IdFrom(r.Text, @"events/(\d+)#feedback");
    if (rateId != null)
    {
        r = await st.Post($"/events/{rateId}/feedback", new() { ["rating"] = "4", ["comment"] = "Test feedback" });
        Check("give feedback on attended event", FlashOf(r.Text).Contains("Thank you"), FlashOf(r.Text));
    }
    r = await newStudent.Post("/events/1/feedback", new() { ["rating"] = "5" });
    Check("feedback from non-attendee blocked (trigger)", FlashOf(r.Text).Contains("Only students who attended"), FlashOf(r.Text));
    r = await st.Post("/clubs/request", new() { ["name"] = "Smoke Test Society", ["category"] = "Other", ["description"] = "A club created by the automated test run.", ["meetingSchedule"] = "", ["contactEmail"] = "" });
    Check("request a new club", FlashOf(r.Text).Contains("request was sent"), FlashOf(r.Text));
    r = await newStudent.Post("/clubs/2/apply");
    Check("apply to club", FlashOf(r.Text).Contains("Application sent"), FlashOf(r.Text));
    r = await newStudent.Post("/clubs/2/withdraw");
    Check("withdraw application", FlashOf(r.Text).Contains("withdrew"), FlashOf(r.Text));
    r = await st.Post("/announcements/read-all");
    Check("mark all announcements read", FlashOf(r.Text).Contains("marked as read"), FlashOf(r.Text));

    Console.WriteLine("== Leader cancels the event (notifies registrants)");
    r = await leader.Post($"{L}/events/{evId}/cancel", new() { ["reason"] = "Test cancellation" });
    Check("cancel event", FlashOf(r.Text).Contains("was cancelled"), FlashOf(r.Text));
    r = await st.Get("/announcements");
    Check("registrant received the cancellation notice", r.Text.Contains("Cancelled: Smoke Test Workshop"));

    Console.WriteLine($"\n{checks - failures}/{checks} checks passed");
    return failures > 0 ? 1 : 0;
}
catch (Exception e)
{
    Console.Error.WriteLine(e);
    return 2;
}

record Res(int Status, string Text, string Path);

/// <summary>A browser-like client: keeps the session cookie and follows redirects.</summary>
sealed class Client(string baseUrl)
{
    private static readonly HttpClient Http = new(new HttpClientHandler { AllowAutoRedirect = false, UseCookies = false });
    private string _cookie = "";

    public async Task<Res> Req(string method, string path, Dictionary<string, string>? form = null, int depth = 0)
    {
        using var msg = new HttpRequestMessage(new HttpMethod(method), baseUrl + path);
        if (_cookie.Length > 0) msg.Headers.Add("Cookie", _cookie);
        if (form != null) msg.Content = new FormUrlEncodedContent(form);
        using var res = await Http.SendAsync(msg);
        if (res.Headers.TryGetValues("Set-Cookie", out var sc)) _cookie = sc.First().Split(';')[0];
        var text = await res.Content.ReadAsStringAsync();
        if (Environment.GetEnvironmentVariable("TRACE") != null) Console.WriteLine($"    {method} {path} {(int)res.StatusCode} {res.Headers.Location}");
        if ((int)res.StatusCode == 302)
        {
            var loc = res.Headers.Location!.ToString();
            if (depth > 8) throw new InvalidOperationException("Redirect loop at " + loc);
            if (loc.StartsWith("http")) { var u = new Uri(loc); loc = u.PathAndQuery; }
            return await Req("GET", loc, null, depth + 1);
        }
        return new Res((int)res.StatusCode, text, path);
    }

    public Task<Res> Get(string path) => Req("GET", path);
    public Task<Res> Post(string path, Dictionary<string, string>? form = null) => Req("POST", path, form ?? []);
}
