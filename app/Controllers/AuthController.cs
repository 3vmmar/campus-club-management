// Sign-up (students), login and logout.
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

public sealed class AuthController(Db db) : AppController(db)
{
    [HttpGet("/login")]
    public IActionResult Login() => S.User != null ? Redirect("/") : Page("auth/login", "Log in");

    [HttpPost("/login")]
    public async Task<IActionResult> LoginPost()
    {
        var username = Field("username").Trim();
        var password = Field("password");
        var user = username.Length > 0 ? await Db.One("userByUsername", username) : null;
        var ok = user != null && BCrypt.Net.BCrypt.Verify(password, user.Str("PasswordHash"));
        if (!ok)
        {
            Flash("error", "Wrong username or password.");
            S.FormData = new() { ["username"] = username };
            return Redirect("/login");
        }
        if (user!.Str("AccountStatus") != "Active")
        {
            Flash("error", "This account is deactivated. Please contact the student affairs office.");
            return Redirect("/login");
        }
        await Db.Exec("userTouchLogin", user.Long("UserID"));
        var s = HttpContext.Regenerate();
        var mustChange = user.Long("MustChangePassword") != 0;
        s.User = new SessionUser(user.Long("UserID"), user.Str("Username")!, user.Str("UserType")!)
        {
            Name = $"{user["FirstName"]} {user["LastName"]}",
            MustChangePassword = mustChange,
        };
        if (mustChange)
        {
            Flash("error", "This is a temporary password. Please choose a new password now.");
            return Redirect("/account/password");
        }
        return Redirect("/");
    }

    [HttpPost("/logout")]
    public IActionResult Logout()
    {
        HttpContext.DestroySession();
        return Redirect("/login");
    }

    [HttpGet("/signup")]
    public IActionResult Signup() => S.User != null ? Redirect("/") : Page("auth/signup", "Student sign-up");

    [HttpPost("/signup")]
    public async Task<IActionResult> SignupPost()
    {
        var c = new Check(Body)
            .Str("firstName", "First name", max: 50).Str("lastName", "Last name", max: 50)
            .Str("username", "Username", min: 3, max: 50, pattern: "^[a-zA-Z0-9._-]+$", patternMsg: "Username may contain letters, digits, dots, dashes and underscores only.")
            .Email("email", "E-mail").Str("phone", "Phone", required: false, max: 20, pattern: "^[0-9+ -]{7,20}$", patternMsg: "Phone must contain digits only.")
            .Str("studentNumber", "Student number", pattern: @"^\d{9}$", patternMsg: "Student number must be exactly 9 digits.")
            .OneOf("major", "Major", C.Majors).Int("academicYear", "Academic year", min: 1, max: 6)
            .Password("password", "Password");
        if (Field("password") != Field("password2")) c.Errors.Add("The two passwords do not match.");
        if (!c.Ok) return Fail("/signup", c);
        try
        {
            var hash = BCrypt.Net.BCrypt.HashPassword(c.S("password"), 10);
            await Db.Tx(async t =>
            {
                var r = await t.Exec("userInsert", c.S("username"), hash, c.S("firstName"), c.S("lastName"), c.S("email"), c.S("phone"), "Student", 0);
                var now = DateTime.Now;
                var year = now.Year - c.L("academicYear")!.Value + (now.Month >= 9 ? 1 : 0);
                await t.Exec("studentInsert", r.InsertId, c.S("studentNumber"), c.S("major"), c.L("academicYear"), $"{year}-09-01");
            });
        }
        catch (Exception ex) when (Db.FriendlyError(ex) is { } msg)
        {
            Flash("error", msg);
            S.FormData = new(Body) { ["password"] = "", ["password2"] = "" };
            return Redirect("/signup");
        }
        Flash("ok", "Your account was created. You can log in now.");
        return Redirect("/login");
    }
}
