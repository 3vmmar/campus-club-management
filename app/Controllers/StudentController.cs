// Student functionality: clubs, events, feedback, participation, announcements.
using System.Text.RegularExpressions;
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

public sealed class StudentController(Db db) : AppController(db)
{
    private static bool Started(Row ev) => Check.When(ev["StartDateTime"]) <= DateTime.Now;

    // ---------- dashboard ----------
    [HttpGet("/student"), Guard("Student")]
    public async Task<IActionResult> Dashboard()
    {
        var id = Me.Id;
        var points = await Db.One("myActivityPoints", id);
        var upcoming = await Db.Q("myUpcoming", id);
        var toRate = await Db.Q("pendingFeedback", id);
        var clubs = await Db.Q("myMemberships", id);
        var anns = await Db.Q("studentAnnouncements", id, id, id, id);
        var unread = anns.Where(a => !Js.Truthy(a["ReadAt"])).ToList();
        return Page("student/dashboard", "Home", new
        {
            points, upcoming, toRate,
            clubs = clubs.Where(c => c.Str("Status") == "Active").ToList(),
            pendingApps = clubs.Where(c => c.Str("Status") == "Pending").ToList(),
            unread = unread.Take(4).ToList(),
            unreadCount = unread.Count,
        });
    }

    // ---------- clubs ----------
    [HttpGet("/clubs"), Guard("Student")]
    public async Task<IActionResult> Clubs()
    {
        var q = QueryValue("q");
        var category = C.ClubCategories.Contains(Request.Query["category"].ToString()) ? Request.Query["category"].ToString() : "";
        var sort = new[] { "activity", "members", "name" }.Contains(Request.Query["sort"].ToString()) ? Request.Query["sort"].ToString() : "name";
        var clubs = await Db.Q("browseClubs", Me.Id, q, q, q, category, category, sort, sort);
        return Page("student/clubs", "Browse clubs", new { clubs, f = new { q, category, sort } });
    }

    [HttpGet("/clubs/request"), Guard("Student")]
    public async Task<IActionResult> ClubRequest() =>
        Page("student/club_request", "Request a new club", new { requests = await Db.Q("myClubRequests", Me.Id) });

    [HttpPost("/clubs/request"), Guard("Student")]
    public async Task<IActionResult> ClubRequestPost()
    {
        var c = new Check(Body).Str("name", "Club name", min: 3, max: 100).OneOf("category", "Category", C.ClubCategories)
            .Str("description", "Description", min: 20, max: 1000).Str("meetingSchedule", "Meeting schedule", required: false, max: 100)
            .Email("contactEmail", "Contact e-mail", required: false);
        if (!c.Ok) return Fail("/clubs/request", c);
        return await Attempt("/clubs/request",
            () => Db.Exec("clubRequestInsert", c.S("name"), c.S("category"), c.S("description"), c.S("meetingSchedule"), c.S("contactEmail"), Me.Id),
            "Your request was sent to the student affairs office. You will become the President when it is approved.");
    }

    [HttpGet("/clubs/{id:long}"), Guard("Student")]
    public async Task<IActionResult> Club(long id)
    {
        var club = await Db.One("clubDetail", id);
        if (club == null || !new[] { "Active", "Suspended" }.Contains(club.Str("Status")))
            return ErrorPage(404, "Club not found", "This club does not exist or is not active.");
        return Page("student/club", club.Str("Name")!, new
        {
            club,
            board = await Db.Q("clubBoard", id),
            events = await Db.Q("clubUpcomingEvents", id),
            membership = await Db.One("myMembership", Me.Id, id),
        });
    }

    [HttpPost("/clubs/{id:long}/apply"), Guard("Student")]
    public async Task<IActionResult> Apply(long id)
    {
        var club = await Db.One("clubDetail", id);
        if (club == null || club.Str("Status") != "Active") { Flash("error", "This club is not accepting members."); return Redirect($"/clubs/{id}"); }
        var m = await Db.One("myMembership", Me.Id, id);
        if (m != null && new[] { "Active", "Pending" }.Contains(m.Str("Status"))) { Flash("error", "You already applied to or belong to this club."); return Redirect($"/clubs/{id}"); }
        return await Attempt($"/clubs/{id}", () => m != null ? Db.Exec("membershipReapply", Me.Id, id) : Db.Exec("membershipApply", Me.Id, id),
            "Application sent. A club leader will review it.");
    }

    [HttpPost("/clubs/{id:long}/withdraw"), Guard("Student")]
    public Task<IActionResult> Withdraw(long id) =>
        Attempt($"/clubs/{id}", () => Db.Exec("membershipWithdraw", Me.Id, id), "You withdrew from the club.");

    // ---------- events ----------
    [HttpGet("/events"), Guard("Student")]
    public async Task<IActionResult> Events()
    {
        static bool IsDate(string s) => Regex.IsMatch(s, @"^\d{4}-\d{2}-\d{2}$", RegexOptions.ECMAScript);
        var from = Request.Query["from"].ToString(); from = IsDate(from) ? from : "";
        var to = Request.Query["to"].ToString(); to = IsDate(to) ? to : "";
        var club = long.TryParse(Request.Query["club"], out var cl) ? cl : 0;
        var category = C.EventCategories.Contains(Request.Query["category"].ToString()) ? Request.Query["category"].ToString() : "";
        var q = QueryValue("q");
        object? fromP = from.Length > 0 ? from : null, toP = to.Length > 0 ? to : null;
        var events = await Db.Q("browseEvents", Me.Id, fromP, fromP, toP, toP, club, club, category, category, q, q);
        var clubs = await Db.Q("browseClubs", Me.Id, "", "", "", "", "", "name", "name");
        return Page("student/events", "Upcoming events", new { events, clubs, f = new { from, to, club, category, q } });
    }

    [HttpGet("/events/{id:long}"), Guard]
    public async Task<IActionResult> Event(long id)
    {
        var ev = await Db.One("eventDetail", id);
        if (ev == null) return ErrorPage(404, "Event not found", "This event does not exist.");
        // students only see approved / completed / cancelled events
        if (Me.Type == "Student" && !new[] { "Approved", "Completed", "Cancelled" }.Contains(ev.Str("Status")))
            return ErrorPage(404, "Event not found", "This event is not published.");
        return Page("student/event", ev.Str("Title")!, new
        {
            ev,
            reg = Me.Type == "Student" ? await Db.One("myRegistration", Me.Id, id) : null,
            fb = Me.Type == "Student" ? await Db.One("myFeedback", Me.Id, id) : null,
            feedbackList = await Db.Q("eventFeedbackList", id),
            started = Started(ev),
        });
    }

    [HttpPost("/events/{id:long}/register"), Guard("Student")]
    public async Task<IActionResult> Register(long id)
    {
        var reg = await Db.One("myRegistration", Me.Id, id);
        var ev = await Db.One("eventDetail", id);
        if (ev == null || Started(ev)) { Flash("error", "Registration is closed for this event."); return Redirect($"/events/{id}"); }
        if (reg != null && reg.Str("Status") == "Registered") { Flash("error", "You are already registered."); return Redirect($"/events/{id}"); }
        return await Attempt($"/events/{id}", () => reg != null ? Db.Exec("registrationReactivate", Me.Id, id) : Db.Exec("registrationInsert", Me.Id, id),
            "You are registered. See you there.");
    }

    [HttpPost("/events/{id:long}/cancel"), Guard("Student")]
    public async Task<IActionResult> CancelRegistration(long id)
    {
        var r = await Db.Exec("registrationCancel", Me.Id, id);
        if (r.AffectedRows > 0) Flash("ok", "Your registration was cancelled and your seat was released.");
        else Flash("error", "The registration cannot be cancelled (the event already started).");
        return Redirect($"/events/{id}");
    }

    [HttpPost("/events/{id:long}/feedback"), Guard("Student")]
    public async Task<IActionResult> Feedback(long id)
    {
        var c = new Check(Body).Int("rating", "Rating", min: 1, max: 5).Str("comment", "Comment", required: false, max: 1000);
        if (!c.Ok) return Fail($"/events/{id}", c);
        return await Attempt($"/events/{id}", () => Db.Exec("feedbackUpsert", Me.Id, id, c.L("rating"), c.S("comment")),
            "Thank you for your feedback.");
    }

    // ---------- participation ----------
    [HttpGet("/me/activity"), Guard("Student")]
    public async Task<IActionResult> Activity()
    {
        var id = Me.Id;
        return Page("student/activity", "My activity", new
        {
            points = await Db.One("myActivityPoints", id),
            clubs = await Db.Q("myMemberships", id),
            events = await Db.Q("myRegistrations", id),
            requests = await Db.Q("myClubRequests", id),
        });
    }

    // ---------- announcements ----------
    [HttpGet("/announcements"), Guard]
    public async Task<IActionResult> Announcements()
    {
        var list = Me.Type == "Student"
            ? await Db.Q("studentAnnouncements", Me.Id, Me.Id, Me.Id, Me.Id)
            : await Db.Q("staffAnnouncements", Me.Type, Me.Id, Me.Id);
        return Page("announcements", "Announcements", new { list });
    }

    [HttpPost("/announcements/{id:long}/read"), Guard("Student")]
    public async Task<IActionResult> MarkRead(long id)
    {
        await Db.Exec("markRead", Me.Id, id);
        return Redirect("/announcements");
    }

    [HttpPost("/announcements/read-all"), Guard("Student")]
    public async Task<IActionResult> MarkAllRead()
    {
        var list = await Db.Q("studentAnnouncements", Me.Id, Me.Id, Me.Id, Me.Id);
        foreach (var a in list.Where(a => !Js.Truthy(a["ReadAt"]))) await Db.Exec("markRead", Me.Id, a["AnnouncementID"]);
        Flash("ok", "All announcements are marked as read.");
        return Redirect("/announcements");
    }
}
