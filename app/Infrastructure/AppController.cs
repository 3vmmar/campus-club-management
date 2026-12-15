// Base class of all controllers: session, flash messages, form data,
// page rendering and the "try a database action" helper.
using CampusClub.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;

namespace CampusClub.Infrastructure;

public abstract class AppController(Db db) : Controller
{
    protected Db Db { get; } = db;

    protected SessionData S => HttpContext.Session();

    /// <summary>The logged-in user (set by the [Guard] filter on protected actions).</summary>
    protected SessionUser Me => S.User!;

    protected void Flash(string type, string text) => HttpContext.Flash(type, text);

    private Dictionary<string, string>? _body;

    /// <summary>The submitted form, one value per field (repeated fields joined by commas).</summary>
    protected Dictionary<string, string> Body => _body ??= Request.HasFormContentType
        ? Request.Form.ToDictionary(kv => kv.Key, kv => string.Join(",", kv.Value.ToArray()))
        : [];

    protected string Field(string name) => Body.TryGetValue(name, out var v) ? v : "";

    protected string QueryValue(string name) => Request.Query[name].FirstOrDefault()?.Trim() ?? "";

    /// <summary>Renders Views/{view}.cshtml with a page title and named values for the page.</summary>
    protected ViewResult Page(string view, string title, object? locals = null, int status = 200)
    {
        ViewData["title"] = title;
        if (locals != null)
            foreach (var p in locals.GetType().GetProperties())
                ViewData[p.Name] = p.GetValue(locals);
        var result = View($"~/Views/{view}.cshtml");
        result.StatusCode = status;
        return result;
    }

    public ViewResult ErrorPage(int status, string title, string message) => Page("error", title, new { message }, status);

    /// <summary>Shows the validation errors and sends the user back to the form, keeping what they typed.</summary>
    protected IActionResult Fail(string back, Check check, Dictionary<string, string>? keep = null)
    {
        foreach (var e in check.Errors) Flash("error", e);
        S.FormData = keep ?? Body;
        return Redirect(back);
    }

    /// <summary>
    /// Runs a database action. A business-rule error (trigger, constraint) is shown
    /// to the user and they are sent back; any other error becomes a 500 page.
    /// </summary>
    protected async Task<IActionResult> Attempt(string back, Func<Task> action, string? okMessage)
    {
        try
        {
            await action();
            if (okMessage != null) Flash("ok", okMessage);
        }
        catch (Exception ex) when (Db.FriendlyError(ex) is { } msg)
        {
            Flash("error", msg);
        }
        return Redirect(back);
    }
}

/// <summary>
/// Access control. [Guard] = logged in; [Guard("Student")] = logged in with that
/// account type; Leader = true = active board member of the club in the URL.
/// </summary>
[AttributeUsage(AttributeTargets.Class | AttributeTargets.Method)]
public sealed class GuardAttribute(params string[] types) : Attribute, IAsyncActionFilter
{
    public bool Leader { get; init; }

    public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
    {
        var http = context.HttpContext;
        var user = http.Session().User;
        var controller = (AppController)context.Controller;
        if (user == null) { context.Result = new RedirectResult("/login"); return; }

        var path = http.Request.Path.Value ?? "";
        if (user.MustChangePassword && path != "/account/password" && path != "/logout")
        {
            http.Flash("error", "Please choose a new password before you continue.");
            context.Result = new RedirectResult("/account/password");
            return;
        }

        if (types.Length > 0 && !types.Contains(user.Type))
        {
            context.Result = controller.ErrorPage(403, "Not allowed", "Your account type cannot open this page.");
            return;
        }

        if (Leader)
        {
            // Club Leader = student with an active board role in this club.
            var clubId = long.TryParse(context.RouteData.Values["clubId"]?.ToString(), out var id) ? id : 0;
            var db = http.RequestServices.GetRequiredService<Db>();
            var row = user.Type == "Student" ? await db.One("leaderCheck", user.Id, clubId) : null;
            if (row == null)
            {
                context.Result = controller.ErrorPage(403, "Not allowed", "Only an active board member of this club can manage it.");
                return;
            }
            var club = new Row();
            club.Set("ClubID", clubId);
            club.Set("Name", row["Name"]);
            club.Set("Role", row["Role"]);
            http.Items["club"] = club;
            controller.ViewData["club"] = club;
        }

        await next();
    }
}
