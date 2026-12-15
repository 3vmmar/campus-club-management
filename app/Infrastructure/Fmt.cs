// Formatting helpers used by the pages: dates, money, status badges and bars.
using System.Globalization;
using Microsoft.AspNetCore.Html;

namespace CampusClub.Infrastructure;

public static class Fmt
{
    private static readonly CultureInfo Inv = CultureInfo.InvariantCulture;
    private static readonly string[] Months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    /// <summary>'2026-10-07 18:30:00' -> '7 Oct 2026'.</summary>
    public static string Date(object? s)
    {
        if (!Js.Truthy(s)) return "-";
        var d = s!.ToString()!.Split(' ')[0].Split('-');
        return $"{int.Parse(d[2], Inv)} {Months[int.Parse(d[1], Inv) - 1]} {d[0]}";
    }

    /// <summary>'2026-10-07 18:30:00' -> '7 Oct 2026, 18:30'.</summary>
    public static string DateTime(object? s)
    {
        if (!Js.Truthy(s)) return "-";
        var parts = s!.ToString()!.Split(' ');
        return Date(s) + (parts.Length > 1 ? ", " + parts[1][..Math.Min(5, parts[1].Length)] : "");
    }

    /// <summary>'2026-10-07 18:30:00' -> '18:30'.</summary>
    public static string Time(object? s)
    {
        if (!Js.Truthy(s)) return "";
        var parts = s!.ToString()!.Split(' ');
        return parts.Length > 1 ? parts[1][..Math.Min(5, parts[1].Length)] : "";
    }

    /// <summary>1500.5 -> '1,500.5 EGP'.</summary>
    public static string Money(object? n) => n is null ? "-" : Js.Number(n).ToString("#,##0.##", Inv) + " EGP";

    /// <summary>Database date-time -> value of an &lt;input type="datetime-local"&gt;.</summary>
    public static string ToInput(object? s)
    {
        if (!Js.Truthy(s)) return "";
        var t = s!.ToString()!;
        return t[..Math.Min(16, t.Length)].Replace(' ', 'T');
    }

    public static string Role(object? r) => r?.ToString() == "VicePresident" ? "Vice-President" : r?.ToString() ?? "";

    /// <summary>A number without trailing zeros: 7000.00 -> '7000'.</summary>
    public static string Num(object? n) => Js.Number(n).ToString("0.############", Inv);

    // ---------- HTML snippets ----------
    // escapes the five HTML special characters and keeps every other character as it is
    private static string Esc(object? s) => (s?.ToString() ?? "")
        .Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;").Replace("\"", "&#34;").Replace("'", "&#39;");

    /// <summary>Coloured status label, e.g. Badge("Approved").</summary>
    public static IHtmlContent Badge(object? status) => !Js.Truthy(status) ? HtmlString.Empty
        : new HtmlString($"<span class=\"badge b-{Esc(status!.ToString()!.ToLowerInvariant())}\">{Esc(Role(status))}</span>");

    /// <summary>Horizontal bar for reports: Bar(value, max, label).</summary>
    public static IHtmlContent Bar(object? value, object? max, object? label = null)
    {
        var m = (double)Js.Number(max);
        var pct = m > 0 ? Math.Max(0, Math.Min(100, (double)Js.Number(value) / m * 100)) : 0;
        return new HtmlString($"<div class=\"bar\"><span style=\"width:{pct.ToString("F1", Inv)}%\"></span><em>{Esc(label ?? value)}</em></div>");
    }
}

/// <summary>JavaScript-like truthiness and number conversion for database values.</summary>
public static class Js
{
    public static bool Truthy(object? v) => v switch
    {
        null => false,
        bool b => b,
        string s => s.Length > 0,
        long l => l != 0,
        int i => i != 0,
        decimal d => d != 0,
        double x => x != 0 && !double.IsNaN(x),
        _ => true,
    };

    public static decimal Number(object? v) => v switch
    {
        null => 0m,
        decimal d => d,
        string s => decimal.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out var d) ? d : 0m,
        _ => Convert.ToDecimal(v, CultureInfo.InvariantCulture),
    };

    public static long Long(object? v) => (long)Number(v);
}
