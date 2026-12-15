// Admin (student affairs) functionality.
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

[Guard("Admin")]
[Route("/admin")]
public sealed class AdminController(Db db) : AppController(db)
{
    private static long CurrentFY() => Check.FiscalYearOf(DateTime.UtcNow.ToString("yyyy-MM-dd"));

    [HttpGet("")]
    public async Task<IActionResult> Dashboard()
    {
        var fy = CurrentFY();
        return Page("admin/dashboard", "Home", new
        {
            k = await Db.One("adminKpis", fy, fy),
            fy,
            pendingClubs = await Db.Q("adminClubs", "Pending", "Pending"),
            bookings = await Db.Q("adminBookingQueue"),
            months = await Db.Q("rptEventsPerMonth"),
        });
    }

    // ---------- accounts ----------
    [HttpGet("users")]
    public async Task<IActionResult> Users()
    {
        var q = QueryValue("q");
        var type = new[] { "Student", "Admin", "Advisor" }.Contains(Request.Query["type"].ToString()) ? Request.Query["type"].ToString() : "";
        var status = new[] { "Active", "Inactive" }.Contains(Request.Query["status"].ToString()) ? Request.Query["status"].ToString() : "";
        var users = await Db.Q("adminUsers", q, q, q, type, type, status, status);
        return Page("admin/users", "User accounts", new { users, f = new { q, type, status } });
    }

    [HttpPost("users/{id:long}/status")]
    public async Task<IActionResult> UserStatus(long id)
    {
        var status = Field("status") == "Inactive" ? "Inactive" : "Active";
        if (id == Me.Id) { Flash("error", "You cannot deactivate your own account."); return Redirect("/admin/users"); }
        // go back to the filtered list the admin came from (same site only)
        var back = "/admin/users";
        if (Uri.TryCreate(Request.Headers.Referer.ToString(), UriKind.Absolute, out var referer) && referer.AbsolutePath.StartsWith("/admin/users"))
            back = referer.PathAndQuery;
        return await Attempt(back, () => Db.Exec("userSetStatus", status, id), $"The account is now {status.ToLowerInvariant()}.");
    }

    [HttpGet("users/new")]
    public IActionResult NewUser()
    {
        var type = Request.Query["type"] == "Advisor" ? "Advisor" : "Admin";
        return Page("admin/user_new", type == "Admin" ? "Create an admin" : "Create a faculty advisor", new { type });
    }

    [HttpPost("users/new")]
    public async Task<IActionResult> NewUserPost()
    {
        var type = Field("type") == "Advisor" ? "Advisor" : "Admin";
        var back = $"/admin/users/new?type={type}";
        var c = new Check(Body).Str("firstName", "First name", max: 50).Str("lastName", "Last name", max: 50)
            .Str("username", "Username", min: 3, max: 50, pattern: "^[a-zA-Z0-9._-]+$", patternMsg: "Username may contain letters, digits, dots, dashes and underscores only.")
            .Email("email", "E-mail").Str("phone", "Phone", required: false, max: 20, pattern: "^[0-9+ -]{7,20}$")
            .Password("password", "Temporary password");
        if (type == "Admin") c.Str("position", "Position", max: 60).Str("office", "Office", required: false, max: 60);
        else c.Str("staffNumber", "Staff number", max: 15).Str("title", "Academic title", max: 30).Str("department", "Department", max: 60).Str("office", "Office", required: false, max: 60);
        if (!c.Ok) return Fail(back, c);
        try
        {
            var hash = BCrypt.Net.BCrypt.HashPassword(c.S("password"), 10);
            await Db.Tx(async t =>
            {
                // MustChangePassword = 1: the new user must replace the temporary password
                var r = await t.Exec("userInsert", c.S("username"), hash, c.S("firstName"), c.S("lastName"), c.S("email"), c.S("phone"), type, 1);
                if (type == "Admin") await t.Exec("adminInsert", r.InsertId, c.S("position"), c.S("office"), Me.Id);
                else await t.Exec("advisorInsert", r.InsertId, c.S("staffNumber"), c.S("title"), c.S("department"), c.S("office"));
            });
        }
        catch (Exception ex) when (Db.FriendlyError(ex) is { } msg)
        {
            Flash("error", msg);
            S.FormData = new(Body) { ["password"] = "" };
            return Redirect(back);
        }
        Flash("ok", $"The {(type == "Admin" ? "admin" : "advisor")} account \"{c.S("username")}\" was created. They must change the temporary password at the first login.");
        return Redirect("/admin/users");
    }

    // ---------- clubs ----------
    [HttpGet("clubs")]
    public async Task<IActionResult> Clubs()
    {
        var status = new[] { "Pending", "Active", "Suspended", "Closed", "Rejected" }.Contains(Request.Query["status"].ToString()) ? Request.Query["status"].ToString() : "";
        return Page("admin/clubs", "Clubs", new
        {
            clubs = await Db.Q("adminClubs", status, status),
            advisors = await Db.Q("advisorsList"),
            status,
        });
    }

    [HttpGet("clubs/{id:long}")]
    public async Task<IActionResult> Club(long id)
    {
        var club = await Db.One("clubDetail", id);
        if (club == null) return ErrorPage(404, "Club not found", "This club does not exist.");
        return Page("admin/club", club.Str("Name")!, new
        {
            club,
            advisors = await Db.Q("advisorsList"),
            board = await Db.Q("clubBoard", id),
            budgets = await Db.Q("clubBudgets", id),
            notes = await Db.Q("clubNotes", id),
            events = await Db.Q("clubEvents", id),
            fy = CurrentFY(),
        });
    }

    [HttpPost("clubs/{id:long}/decide")]
    public Task<IActionResult> DecideClub(long id)
    {
        var approve = Field("decision") == "approve";
        return Attempt($"/admin/clubs/{id}", () => Db.Tx(async t =>
        {
            var r = await t.Exec("clubDecide", approve ? "Active" : "Rejected", Me.Id, id);
            if (r.AffectedRows == 0) throw new BusinessRuleException("This request was already decided.");
            if (approve) await t.Exec("founderBecomesPresident", id);
        }), approve ? "The club is active. Its founder is now the President. Assign an advisor and a budget next." : "The club request was rejected.");
    }

    [HttpPost("clubs/{id:long}/status")]
    public async Task<IActionResult> ClubStatus(long id)
    {
        var status = new[] { "Active", "Suspended", "Closed" }.Contains(Field("status")) ? Field("status") : null;
        if (status == null) { Flash("error", "Invalid status."); return Redirect($"/admin/clubs/{id}"); }
        return await Attempt($"/admin/clubs/{id}", async () =>
        {
            var r = await Db.Exec("clubSetStatus", status, id);
            if (r.AffectedRows == 0) throw new BusinessRuleException("Only active or suspended clubs can change status.");
        }, $"The club is now {status.ToLowerInvariant()}.");
    }

    [HttpPost("clubs/{id:long}/advisor")]
    public async Task<IActionResult> AssignAdvisor(long id)
    {
        var c = new Check(Body).Int("advisorId", "Advisor", min: 1);
        if (!c.Ok) return Fail($"/admin/clubs/{id}", c);
        return await Attempt(Field("back") == "list" ? "/admin/clubs" : $"/admin/clubs/{id}",
            () => Db.Exec("clubAssignAdvisor", c.L("advisorId"), id), "The faculty advisor was assigned.");
    }

    // ---------- budgets ----------
    [HttpGet("budgets")]
    public async Task<IActionResult> Budgets()
    {
        var years = (await Db.Q("budgetYears")).Select(r => r.Long("FiscalYear")).ToList();
        var fy = long.TryParse(Request.Query["fy"], out var y) && y != 0 ? y : CurrentFY();
        if (!years.Contains(fy)) years.Insert(0, fy);
        return Page("admin/budgets", "Budgets", new
        {
            rows = await Db.Q("adminBudgets", fy, fy),
            byCat = await Db.Q("rptSpendingByCategory", fy),
            fy,
            years = new[] { CurrentFY() + 1 }.Concat(years).Distinct().OrderByDescending(x => x).ToList(),
        });
    }

    [HttpPost("budgets")]
    public async Task<IActionResult> BudgetsPost()
    {
        var c = new Check(Body).Int("clubId", "Club", min: 1).Int("fy", "Fiscal year", min: 2000, max: 2100)
            .Money("amount", "Amount", min: 0, max: 10000000).Str("notes", "Notes", required: false, max: 500);
        var back = $"/admin/budgets?fy={(long.TryParse(Field("fy"), out var f) && f != 0 ? f.ToString() : "")}";
        if (!c.Ok) return Fail(back, c);
        return await Attempt(back, async () =>
        {
            var exists = await Db.One("budgetExists", c.L("clubId"), c.L("fy"));
            if (exists != null) await Db.Exec("budgetAdjust", c.M("amount"), Me.Id, c.S("notes"), c.L("clubId"), c.L("fy"));
            else await Db.Exec("budgetInsert", c.L("clubId"), c.L("fy"), c.M("amount"), Me.Id, c.S("notes"));
        }, "The budget was saved.");
    }

    // ---------- venues ----------
    [HttpGet("venues")]
    public async Task<IActionResult> Venues() => Page("admin/venues", "Venues", new { venues = await Db.Q("adminVenues") });

    [HttpGet("venues/new")]
    public IActionResult NewVenue() => Page("admin/venue_form", "Add a venue", new { venue = (Row?)null });

    [HttpGet("venues/{id:long}/edit")]
    public async Task<IActionResult> EditVenue(long id)
    {
        var venue = await Db.One("venueById", id);
        if (venue == null) return ErrorPage(404, "Venue not found", "This venue does not exist.");
        return Page("admin/venue_form", $"Edit {venue["Name"]}", new { venue });
    }

    [HttpPost("venues/new")]
    public Task<IActionResult> NewVenuePost() => SaveVenue(null);

    [HttpPost("venues/{id:long}/edit")]
    public Task<IActionResult> EditVenuePost(long id) => SaveVenue(id);

    private async Task<IActionResult> SaveVenue(long? id)
    {
        var back = id != null ? $"/admin/venues/{id}/edit" : "/admin/venues/new";
        var c = new Check(Body).Str("name", "Name", min: 3, max: 80).OneOf("venueType", "Type", C.VenueTypes)
            .Str("building", "Building", max: 50).Str("roomNumber", "Room number", required: false, max: 15).Int("capacity", "Capacity", min: 1, max: 10000);
        if (!c.Ok) return Fail(back, c);
        var facilities = Request.Form["facilities"].Select(x => (x ?? "").Trim()).Where(x => x.Length > 0)
            .Concat(Field("otherFacilities").Split(',').Select(x => x.Trim()).Where(x => x.Length > 0))
            .Select(x => x[..Math.Min(40, x.Length)])
            .Distinct().ToList();
        return await Attempt("/admin/venues", () => Db.Tx(async t =>
        {
            var venueId = id ?? 0;
            if (id != null) await t.Exec("venueUpdate", c.S("name"), c.S("venueType"), c.S("building"), c.S("roomNumber"), c.L("capacity"), id);
            else venueId = (await t.Exec("venueInsert", c.S("name"), c.S("venueType"), c.S("building"), c.S("roomNumber"), c.L("capacity"))).InsertId;
            await t.Exec("venueFacilitiesClear", venueId);
            foreach (var f in facilities) await t.Exec("venueFacilityInsert", venueId, f);
        }), id != null ? "The venue was updated." : "The venue was added.");
    }

    [HttpPost("venues/{id:long}/status")]
    public Task<IActionResult> VenueStatus(long id)
    {
        var status = Field("status") == "Retired" ? "Retired" : "Active";
        return Attempt("/admin/venues", () => Db.Exec("venueSetStatus", status, id),
            status == "Retired" ? "The venue is retired and can no longer be booked." : "The venue is active again.");
    }

    // ---------- bookings ----------
    [HttpGet("bookings")]
    public async Task<IActionResult> Bookings() => Page("admin/bookings", "Venue bookings", new
    {
        queue = await Db.Q("adminBookingQueue"),
        upcoming = await Db.Q("adminBookingsUpcoming"),
    });

    [HttpPost("bookings/{id:long}/decide")]
    public async Task<IActionResult> DecideBooking(long id)
    {
        var decision = new[] { "confirm", "reject", "override" }.Contains(Field("decision")) ? Field("decision") : null;
        var note = Field("note").Trim();
        string? noteOrNull = note.Length > 0 ? note[..Math.Min(500, note.Length)] : null;
        if (decision == null) { Flash("error", "Invalid decision."); return Redirect("/admin/bookings"); }
        if (decision == "reject" && noteOrNull == null) { Flash("error", "Please give a reason when rejecting a booking."); return Redirect("/admin/bookings"); }
        return await Attempt("/admin/bookings", () => Db.Tx(async t =>
        {
            var b = await t.One("bookingById", id);
            if (b == null || b.Str("Status") != "Requested") throw new BusinessRuleException("This request was already handled.");
            if (decision == "override")
                await t.Exec("bookingOverrideConflicts", Me.Id, $"Overridden by booking #{id}.", b["VenueID"], id, b["EndTime"], b["StartTime"]);
            await t.Exec("bookingDecide", decision == "reject" ? "Rejected" : "Confirmed", Me.Id,
                noteOrNull ?? (decision == "override" ? "Confirmed by override." : "Confirmed."), id);
        }), decision == "reject" ? "The booking was rejected."
            : decision == "override" ? "The booking was confirmed and the conflicting bookings were overridden." : "The booking was confirmed.");
    }

    // ---------- announcements ----------
    [HttpGet("announcements")]
    public async Task<IActionResult> Announcements() => Page("admin/announcements", "Announcements", new { list = await Db.Q("adminAnnouncements") });

    [HttpPost("announcements")]
    public async Task<IActionResult> AnnouncementsPost()
    {
        var c = new Check(Body).OneOf("audience", "Audience", C.AdminAudiences.Select(a => a.Key)).Str("title", "Title", min: 3, max: 150).Str("body", "Message", min: 5, max: 4000);
        if (!c.Ok) return Fail("/admin/announcements", c);
        return await Attempt("/admin/announcements",
            () => Db.Exec("announcementInsert", Me.Id, null, null, c.S("title"), c.S("body"), c.S("audience")),
            "The announcement was published.");
    }

    // ---------- reports ----------
    [HttpGet("reports")]
    public async Task<IActionResult> Reports()
    {
        var years = (await Db.Q("budgetYears")).Select(r => r.Long("FiscalYear")).ToList();
        var fy = long.TryParse(Request.Query["fy"], out var y) && years.Contains(y) ? y : CurrentFY();
        return Page("admin/reports", "Reports", new
        {
            fy, years,
            clubs = await Db.Q("rptClubEngagement", fy),
            months = await Db.Q("rptEventsPerMonth"),
            categories = await Db.Q("rptCategoryStats"),
            budgets = await Db.Q("rptBudgetByClub", fy),
            spending = await Db.Q("rptSpendingByCategory", fy),
            venues = await Db.Q("rptVenueUsage"),
            top = await Db.Q("rptTopStudents"),
            majors = await Db.Q("rptParticipationByMajor"),
            k = await Db.One("adminKpis", fy, fy),
        });
    }
}
