// Server-side validation of submitted forms. Every rule that the browser
// checks is checked again here, because a request can be sent without the form.
using System.Globalization;
using System.Text.RegularExpressions;

namespace CampusClub.Infrastructure;

public sealed class Check(IReadOnlyDictionary<string, string> body)
{
    private static readonly CultureInfo Inv = CultureInfo.InvariantCulture;
    // ECMAScript mode: \d and \s mean ASCII digits and spaces, as in the browser's pattern attribute
    private static Regex Rx(string pattern) => new(pattern, RegexOptions.ECMAScript | RegexOptions.CultureInvariant);

    public List<string> Errors { get; } = [];
    public Dictionary<string, object?> Values { get; } = [];

    private string Raw(string name) => body.TryGetValue(name, out var v) ? v : "";

    public string? S(string name) => Values.GetValueOrDefault(name) as string;
    public long? L(string name) => Values.GetValueOrDefault(name) as long?;
    public decimal? M(string name) => Values.GetValueOrDefault(name) as decimal?;

    public Check Str(string name, string label, bool required = true, int min = 0, int max = 255, string? pattern = null, string? patternMsg = null)
    {
        var v = Raw(name).Trim();
        if (v.Length == 0) { if (required) Errors.Add($"{label} is required."); Values[name] = null; return this; }
        if (v.Length < min) Errors.Add($"{label} must be at least {min} characters.");
        if (v.Length > max) Errors.Add($"{label} must be at most {max} characters.");
        if (pattern != null && !Rx(pattern).IsMatch(v)) Errors.Add(patternMsg ?? $"{label} has an invalid format.");
        Values[name] = v;
        return this;
    }

    public Check Email(string name, string label, bool required = true) =>
        Str(name, label, required, max: 100, pattern: @"^[^\s@]+@[^\s@]+\.[^\s@]+$", patternMsg: $"{label} must be a valid e-mail address.");

    public Check Int(string name, string label, bool required = true, long min = long.MinValue, long max = long.MaxValue)
    {
        var raw = Raw(name).Trim();
        if (raw.Length == 0) { if (required) Errors.Add($"{label} is required."); Values[name] = null; return this; }
        if (!decimal.TryParse(raw, NumberStyles.Float, Inv, out var d) || d != decimal.Truncate(d))
        {
            Errors.Add($"{label} must be a whole number.");
            Values[name] = null;
            return this;
        }
        var v = (long)d;
        if (v < min || v > max)
            Errors.Add($"{label} must be between {(min == long.MinValue ? "-Infinity" : min)} and {(max == long.MaxValue ? "Infinity" : max)}.");
        Values[name] = v;
        return this;
    }

    public Check Money(string name, string label, decimal min = 0, decimal max = 10000000)
    {
        var raw = Raw(name).Trim();
        Values[name] = null;
        if (raw.Length == 0) Errors.Add($"{label} is required.");
        else if (!Rx(@"^\d+(\.\d{1,2})?$").IsMatch(raw)) Errors.Add($"{label} must be an amount like 1500 or 1500.50.");
        else
        {
            var v = decimal.Parse(raw, Inv);
            if (v < min || v > max) Errors.Add($"{label} must be between {min} and {max}.");
            Values[name] = v;
        }
        return this;
    }

    public Check OneOf(string name, string label, IEnumerable<string> allowed, bool required = true)
    {
        var v = Raw(name).Trim();
        if (v.Length == 0) { if (required) Errors.Add($"{label} is required."); Values[name] = null; return this; }
        if (!allowed.Contains(v)) Errors.Add($"{label} has an invalid value.");
        Values[name] = v;
        return this;
    }

    /// <summary>Value of an &lt;input type="datetime-local"&gt; ('2027-01-20T10:00'), stored as '2027-01-20 10:00:00'.</summary>
    public Check DateTime(string name, string label, bool required = true, bool future = false)
    {
        var raw = Raw(name).Trim();
        if (raw.Length == 0) { if (required) Errors.Add($"{label} is required."); Values[name] = null; return this; }
        if (!Rx(@"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$").IsMatch(raw)
            || !System.DateTime.TryParseExact(raw, "yyyy-MM-dd'T'HH:mm", Inv, DateTimeStyles.None, out var when))
        {
            Errors.Add($"{label} is not a valid date and time.");
            return this;
        }
        if (future && when <= System.DateTime.Now) Errors.Add($"{label} must be in the future.");
        Values[name] = raw.Replace('T', ' ') + ":00";
        return this;
    }

    public Check Password(string name, string label)
    {
        var v = body.TryGetValue(name, out var p) ? p : "";
        if (v.Length < 8) Errors.Add($"{label} must be at least 8 characters.");
        else if (!Rx("[A-Za-z]").IsMatch(v) || !Rx(@"\d").IsMatch(v)) Errors.Add($"{label} must contain letters and numbers.");
        Values[name] = v;
        return this;
    }

    public bool Ok => Errors.Count == 0;

    /// <summary>Academic (fiscal) year of a date: it starts in September.</summary>
    public static int FiscalYearOf(string date)
    {
        var d = System.DateTime.ParseExact(date[..10], "yyyy-MM-dd", Inv);
        return d.Month >= 9 ? d.Year : d.Year - 1;
    }

    /// <summary>Database date-time text -> DateTime (local time, as stored).</summary>
    public static System.DateTime When(object? s) =>
        System.DateTime.ParseExact(s!.ToString()!, ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"], Inv, DateTimeStyles.None);
}
