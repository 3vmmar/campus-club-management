// Own account: profile and password (every user type).
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

[Guard]
public sealed class AccountController(Db db) : AppController(db)
{
    [HttpGet("/account")]
    public async Task<IActionResult> Profile()
    {
        var user = await Db.One("userById", Me.Id);
        var detailQuery = Me.Type switch { "Student" => "studentProfile", "Advisor" => "advisorProfile", _ => "adminProfile" };
        var details = await Db.One(detailQuery, Me.Id);
        return Page("account/profile", "My account", new { user, details });
    }

    [HttpPost("/account")]
    public async Task<IActionResult> ProfilePost()
    {
        var c = new Check(Body).Str("firstName", "First name", max: 50).Str("lastName", "Last name", max: 50)
            .Email("email", "E-mail").Str("phone", "Phone", required: false, max: 20, pattern: "^[0-9+ -]{7,20}$", patternMsg: "Phone must contain digits only.");
        if (!c.Ok) return Fail("/account", c);
        return await Attempt("/account", async () =>
        {
            await Db.Exec("userUpdateProfile", c.S("firstName"), c.S("lastName"), c.S("email"), c.S("phone"), Me.Id);
            Me.Name = $"{c.S("firstName")} {c.S("lastName")}";
        }, "Your details were saved.");
    }

    [HttpGet("/account/password")]
    public IActionResult Password() => Page("account/password", "Change password");

    [HttpPost("/account/password")]
    public async Task<IActionResult> PasswordPost()
    {
        var user = await Db.One("userById", Me.Id);
        var c = new Check(Body).Password("newPassword", "New password");
        if (!BCrypt.Net.BCrypt.Verify(Field("currentPassword"), user!.Str("PasswordHash"))) c.Errors.Add("The current password is wrong.");
        if (Field("newPassword") != Field("newPassword2")) c.Errors.Add("The two new passwords do not match.");
        if (Field("newPassword").Length > 0 && Field("newPassword") == Field("currentPassword")) c.Errors.Add("The new password must be different from the current one.");
        if (!c.Ok) return Fail("/account/password", c);
        await Db.Exec("userUpdatePassword", BCrypt.Net.BCrypt.HashPassword(c.S("newPassword"), 10), Me.Id);
        Me.MustChangePassword = false;
        Flash("ok", "Your password was changed.");
        return Redirect(Me.Type switch { "Admin" => "/admin", "Advisor" => "/advisor", "Student" => "/student", _ => "/" });
    }
}
