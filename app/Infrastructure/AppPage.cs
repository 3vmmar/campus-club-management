// Base class of every Razor page: gives the pages the logged-in user,
// flash messages, the previous form input and the formatting helpers.
using CampusClub.Data;
using Microsoft.AspNetCore.Html;
using Microsoft.AspNetCore.Mvc.Razor;

namespace CampusClub.Infrastructure;

/// <summary>Values available to every page (set once per request).</summary>
public sealed class PageLocals
{
    public SessionUser? Me { get; init; }
    public List<FlashMessage> Flash { get; init; } = [];
    public Row Form { get; init; } = new();
    public string Path { get; init; } = "/";
    public List<Row> LeaderClubs { get; init; } = [];
}

public abstract class AppPage : RazorPage<object>
{
    private PageLocals Locals => (PageLocals)Context.Items[nameof(PageLocals)]!;

    public SessionUser? Me => Locals.Me;
    public List<FlashMessage> FlashMessages => Locals.Flash;
    /// <summary>What the user typed before a failed submission (missing fields read as null).</summary>
    public dynamic Form => Locals.Form;
    public Row FormRow => Locals.Form;
    public string PathNow => Locals.Path;
    public List<Row> LeaderClubs => Locals.LeaderClubs;

    public string Title => ViewData["title"]?.ToString() ?? "";

    /// <summary>A list of rows passed by the controller.</summary>
    public List<Row> Rows(string key) => ViewData[key] as List<Row> ?? [];

    /// <summary>A value passed by the controller (a row, a number, a text...).</summary>
    public dynamic? V(string key) => ViewData[key];

    public static bool T(object? v) => Js.Truthy(v);
    public static decimal N(object? v) => Js.Number(v);
    public static IHtmlContent Badge(object? status) => Fmt.Badge(status);
    public static IHtmlContent Bar(object? value, object? max, object? label = null) => Fmt.Bar(value, max, label);

    /// <summary>"selected" / "checked" when the condition holds.</summary>
    public static IHtmlContent Sel(bool on) => on ? new HtmlString("selected") : HtmlString.Empty;
    public static IHtmlContent Chk(bool on) => on ? new HtmlString("checked") : HtmlString.Empty;

    public static string Stars(long n) => new string('★', (int)n) + new string('☆', 5 - (int)n);
}
