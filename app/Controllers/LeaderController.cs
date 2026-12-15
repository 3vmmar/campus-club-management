// Club Leader functionality (a student with an active board role in the club).
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

[Guard("Student", Leader = true)]
[Route("/leader/{clubId:long}")]
public sealed class LeaderController(Db db) : AppController(db)
{
    private Row Club => (Row)HttpContext.Items["club"]!;
    private long ClubId => Club.Long("ClubID");
    private string Base => $"/leader/{ClubId}";

    private async Task<Row?> LoadEvent(long eventId)
    {
        var ev = await Db.One("eventDetail", eventId);
        return ev != null && ev.Long("ClubID") == ClubId ? ev : null;
    }

    private IActionResult EventNotFound() => ErrorPage(404, "Event not found", "This event does not belong to your club.");

    // ---------- dashboard & statistics ----------
    [HttpGet("")]
    public async Task<IActionResult> Dashboard()
    {
        var id = ClubId;
        var stats = await Db.One("clubStats", id, id, id, id, id);
        var budgets = await Db.Q("clubBudgets", id);
        var notes = await Db.Q("clubNotes", id);
        var events = await Db.Q("clubEvents", id);
        var now = DateTime.Now;
        var upcoming = events.Where(e => new[] { "Approved", "Proposed" }.Contains(e.Str("Status")) && Check.When(e["EndDateTime"]) >= now).Reverse().ToList();
        var needAttendance = events.Where(e => e.Str("Status") == "Approved" && Check.When(e["EndDateTime"]) < now).ToList();
        return Page("leader/dashboard", Club.Str("Name")!, new { stats, budget = budgets.FirstOrDefault(), notes, upcoming, needAttendance });
    }

    [HttpGet("reports")]
    public async Task<IActionResult> Reports()
    {
        var id = ClubId;
        var growth = await Db.Q("clubMemberGrowth", id);
        var events = await Db.Q("clubEvents", id);
        var ratings = await Db.Q("clubRatingDistribution", id);
        var budgets = await Db.Q("clubBudgets", id);
        var stats = await Db.One("clubStats", id, id, id, id, id);
        decimal total = 0;
        foreach (var g in growth) { total += Js.Number(g["NewMembers"]); g.Set("Total", total); }
        return Page("leader/reports", "Club statistics", new { growth, events = events.Where(e => e.Str("Status") == "Completed").ToList(), ratings, budgets, stats });
    }

    // ---------- profile ----------
    [HttpGet("profile")]
    public async Task<IActionResult> Profile() => Page("leader/profile", "Club profile", new { clubInfo = await Db.One("clubDetail", ClubId) });

    [HttpPost("profile")]
    public async Task<IActionResult> ProfilePost()
    {
        var c = new Check(Body).Str("description", "Description", min: 20, max: 1000).OneOf("category", "Category", C.ClubCategories)
            .Str("meetingSchedule", "Meeting schedule", required: false, max: 100).Email("contactEmail", "Contact e-mail", required: false);
        if (!c.Ok) return Fail($"{Base}/profile", c);
        return await Attempt($"{Base}/profile",
            () => Db.Exec("clubUpdateProfile", c.S("description"), c.S("category"), c.S("meetingSchedule"), c.S("contactEmail"), ClubId),
            "The club profile was updated.");
    }

    // ---------- members ----------
    [HttpGet("members")]
    public async Task<IActionResult> Members()
    {
        var members = await Db.Q("clubMembers", ClubId);
        return Page("leader/members", "Members", new
        {
            pending = members.Where(m => m.Str("Status") == "Pending").ToList(),
            active = members.Where(m => m.Str("Status") == "Active").ToList(),
        });
    }

    [HttpPost("members/{studentId:long}/decide")]
    public Task<IActionResult> Decide(long studentId)
    {
        var decision = Field("decision") == "accept" ? "Active" : "Rejected";
        return Attempt($"{Base}/members", () => Db.Exec("membershipDecide", decision, decision, ClubId, studentId),
            decision == "Active" ? "The student is now a member." : "The application was rejected.");
    }

    [HttpPost("members/{studentId:long}/role")]
    public async Task<IActionResult> SetRole(long studentId)
    {
        var c = new Check(Body).OneOf("role", "Role", C.BoardRoles);
        if (!c.Ok) return Fail($"{Base}/members", c);
        if (studentId == Me.Id && c.S("role") != "President" && Club.Str("Role") == "President")
        {
            Flash("error", "Assign another President before giving up your own role.");
            return Redirect($"{Base}/members");
        }
        return await Attempt($"{Base}/members", () => Db.Exec("membershipSetRole", c.S("role"), ClubId, studentId), "The role was updated.");
    }

    [HttpPost("members/{studentId:long}/remove")]
    public async Task<IActionResult> Remove(long studentId)
    {
        if (studentId == Me.Id)
        {
            Flash("error", "You cannot remove yourself. Use \"Withdraw\" on the club page instead.");
            return Redirect($"{Base}/members");
        }
        return await Attempt($"{Base}/members", () => Db.Exec("membershipRemove", ClubId, studentId), "The member was removed.");
    }

    // ---------- events ----------
    [HttpGet("events")]
    public async Task<IActionResult> Events() => Page("leader/events", "Events", new { events = await Db.Q("clubEvents", ClubId) });

    private Check EventCheck()
    {
        var c = new Check(Body).Str("title", "Title", min: 3, max: 150).Str("description", "Description", required: false, max: 2000)
            .OneOf("category", "Category", C.EventCategories).DateTime("start", "Start", future: true).DateTime("end", "End")
            .Int("capacity", "Capacity", min: 1, max: 5000).Int("expected", "Expected attendance", required: false, min: 0, max: 5000);
        if (c.S("start") is { } s && c.S("end") is { } e && string.CompareOrdinal(e, s) <= 0) c.Errors.Add("The event must end after it starts.");
        if (c.L("expected") is > 0 and var x && c.L("capacity") is > 0 and var cap && x > cap) c.Errors.Add("Expected attendance cannot exceed the capacity.");
        return c;
    }

    [HttpGet("events/new")]
    public IActionResult NewEvent() => Page("leader/event_form", "Propose an event", new { ev = (Row?)null });

    [HttpPost("events/new")]
    public async Task<IActionResult> NewEventPost()
    {
        var c = EventCheck();
        if (!c.Ok) return Fail($"{Base}/events/new", c);
        long newId;
        try
        {
            var r = await Db.Exec("eventInsert", ClubId, Me.Id, c.S("title"), c.S("description"), c.S("category"), c.S("start"), c.S("end"), c.L("expected"), c.L("capacity"));
            newId = r.InsertId;
        }
        catch (Exception ex) when (Db.FriendlyError(ex) is { } msg)
        {
            Flash("error", msg);
            S.FormData = Body;
            return Redirect($"{Base}/events/new");
        }
        Flash("ok", "The proposal was sent to your faculty advisor. Next, request a venue for it.");
        return Redirect($"{Base}/events/{newId}");
    }

    [HttpGet("events/{eventId:long}")]
    public async Task<IActionResult> Event(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var s = ev["StartDateTime"]; var e = ev["EndDateTime"];
        var fy = Check.FiscalYearOf(ev.Str("StartDateTime")!);
        var bookings = await Db.Q("eventBookings", eventId);
        var now = DateTime.Now;
        return Page("leader/event", ev.Str("Title")!, new
        {
            ev, bookings,
            registrants = await Db.Q("eventRegistrants", eventId),
            expenses = await Db.Q("eventExpenses", eventId),
            venues = await Db.Q("venuesForEvent", e, s, ev["Capacity"]),
            budget = await Db.One("budgetExists", ClubId, fy),
            fiscalYear = (long)fy,
            started = Check.When(s) <= now,
            ended = Check.When(e) <= now,
            hasLiveBooking = bookings.Any(b => new[] { "Requested", "Confirmed" }.Contains(b.Str("Status"))),
        });
    }

    [HttpGet("events/{eventId:long}/edit")]
    public async Task<IActionResult> EditEvent(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        if (ev.Str("Status") != "Proposed")
        {
            Flash("error", "Only proposals can be edited. Use \"Reschedule\" for approved events.");
            return Redirect($"{Base}/events/{eventId}");
        }
        return Page("leader/event_form", "Edit proposal", new { ev });
    }

    [HttpPost("events/{eventId:long}/edit")]
    public async Task<IActionResult> EditEventPost(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var c = EventCheck();
        if (!c.Ok) return Fail($"{Base}/events/{eventId}/edit", c);
        return await Attempt($"{Base}/events/{eventId}", async () =>
        {
            var r = await Db.Exec("eventUpdateProposal", c.S("title"), c.S("description"), c.S("category"), c.S("start"), c.S("end"), c.L("expected"), c.L("capacity"), eventId, ClubId);
            if (r.AffectedRows == 0) throw new BusinessRuleException("This event can no longer be edited.");
        }, "The proposal was updated.");
    }

    [HttpPost("events/{eventId:long}/reschedule")]
    public async Task<IActionResult> Reschedule(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var c = new Check(Body).DateTime("start", "New start", future: true).DateTime("end", "New end");
        if (c.S("start") is { } s && c.S("end") is { } e && string.CompareOrdinal(e, s) <= 0) c.Errors.Add("The event must end after it starts.");
        if (!c.Ok) return Fail($"{Base}/events/{eventId}", c);
        var reason = Field("reason");
        var title = ev.Str("Title");
        return await Attempt($"{Base}/events/{eventId}", () => Db.Tx(async t =>
        {
            var r = await t.Exec("eventReschedule", c.S("start"), c.S("end"), eventId, ClubId);
            if (r.AffectedRows == 0) throw new BusinessRuleException("Only approved events can be rescheduled.");
            await t.Exec("bookingsCancelForEvent", "Event rescheduled by the club.", eventId);
            await t.Exec("announcementInsert", Me.Id, null, eventId, $"Rescheduled: {title}",
                $"\"{title}\" has been moved to {Fmt.DateTime(c.S("start"))}. The new date needs advisor approval; your registration stays valid."
                + (reason.Length > 0 ? " Reason: " + reason[..Math.Min(300, reason.Length)] : ""),
                "EventRegistrants");
        }), "The event was rescheduled and registered students were notified. It needs advisor approval and a new venue booking.");
    }

    [HttpPost("events/{eventId:long}/cancel")]
    public async Task<IActionResult> CancelEvent(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var reason = Field("reason").Trim();
        reason = reason[..Math.Min(300, reason.Length)];
        return await Attempt($"{Base}/events/{eventId}", () => Db.Tx(async t =>
        {
            var r = await t.Exec("eventCancel", eventId, ClubId);
            if (r.AffectedRows == 0) throw new BusinessRuleException("This event cannot be cancelled.");
            await t.Exec("bookingsCancelForEvent", "Event cancelled by the club.", eventId);
            if (ev.Long("RegisteredCount") > 0)
                await t.Exec("announcementInsert", Me.Id, null, eventId, $"Cancelled: {ev["Title"]}",
                    $"Unfortunately \"{ev["Title"]}\" planned for {Fmt.DateTime(ev["StartDateTime"])} has been cancelled." + (reason.Length > 0 ? " Reason: " + reason : ""),
                    "EventRegistrants");
        }), "The event was cancelled, its venue booking released and registered students notified.");
    }

    [HttpPost("events/{eventId:long}/complete")]
    public async Task<IActionResult> Complete(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var r = await Db.Exec("eventComplete", eventId, ClubId);
        Flash(r.AffectedRows > 0 ? "ok" : "error", r.AffectedRows > 0 ? "The event is marked as completed." : "Only approved events that have ended can be completed.");
        return Redirect($"{Base}/events/{eventId}");
    }

    [HttpPost("events/{eventId:long}/book")]
    public async Task<IActionResult> Book(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var c = new Check(Body).Int("venueId", "Venue", min: 1).DateTime("start", "Booking start").DateTime("end", "Booking end");
        if (c.S("start") is { } s && c.S("end") is { } e && string.CompareOrdinal(e, s) <= 0) c.Errors.Add("The booking must end after it starts.");
        if (!new[] { "Proposed", "Approved" }.Contains(ev.Str("Status"))) c.Errors.Add("Venues can only be requested for proposed or approved events.");
        if (!c.Ok) return Fail($"{Base}/events/{eventId}", c);
        return await Attempt($"{Base}/events/{eventId}", () => Db.Exec("bookingInsert", eventId, c.L("venueId"), Me.Id, c.S("start"), c.S("end")),
            "Venue requested. The student affairs office will confirm it.");
    }

    [HttpPost("events/{eventId:long}/attendance")]
    public async Task<IActionResult> Attendance(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        if (Check.When(ev["StartDateTime"]) > DateTime.Now)
        {
            Flash("error", "Attendance can be recorded once the event has started.");
            return Redirect($"{Base}/events/{eventId}");
        }
        var entries = Body.Where(kv => System.Text.RegularExpressions.Regex.IsMatch(kv.Key, @"^att_\d+$", System.Text.RegularExpressions.RegexOptions.ECMAScript)
                                       && new[] { "Attended", "Absent", "Pending" }.Contains(kv.Value)).ToList();
        return await Attempt($"{Base}/events/{eventId}", () => Db.Tx(async t =>
        {
            foreach (var (k, v) in entries) await t.Exec("attendanceSet", v, eventId, long.Parse(k[4..]));
        }), $"Attendance saved for {entries.Count} students.");
    }

    [HttpPost("events/{eventId:long}/expense")]
    public async Task<IActionResult> Expense(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var c = new Check(Body).Money("amount", "Amount", min: 1, max: 1000000).OneOf("category", "Category", C.ExpenseCategories)
            .Str("description", "Description", min: 5, max: 500);
        if (!new[] { "Proposed", "Approved", "Completed" }.Contains(ev.Str("Status"))) c.Errors.Add("Expenses can only be requested for active or completed events.");
        if (!c.Ok) return Fail($"{Base}/events/{eventId}", c);
        var fy = Check.FiscalYearOf(ev.Str("StartDateTime")!);
        if (await Db.One("budgetExists", ev["ClubID"], fy) == null)
        {
            Flash("error", $"Your club has no budget for fiscal year {fy}/{fy + 1}. Ask the administration to allocate one.");
            return Redirect($"{Base}/events/{eventId}");
        }
        return await Attempt($"{Base}/events/{eventId}",
            () => Db.Exec("expenseInsert", eventId, ev["ClubID"], fy, Me.Id, c.M("amount"), c.S("category"), c.S("description")),
            "The expense request was sent to your faculty advisor.");
    }

    [HttpPost("events/{eventId:long}/notify")]
    public async Task<IActionResult> Notify(long eventId)
    {
        var ev = await LoadEvent(eventId);
        if (ev == null) return EventNotFound();
        var c = new Check(Body).Str("title", "Title", min: 3, max: 150).Str("body", "Message", min: 5, max: 4000);
        if (!c.Ok) return Fail($"{Base}/events/{eventId}", c);
        return await Attempt($"{Base}/events/{eventId}",
            () => Db.Exec("announcementInsert", Me.Id, null, eventId, c.S("title"), c.S("body"), "EventRegistrants"),
            "The message was sent to the registered students.");
    }

    // ---------- money ----------
    [HttpGet("expenses")]
    public async Task<IActionResult> Expenses() => Page("leader/expenses", "Budget & expenses", new
    {
        expenses = await Db.Q("clubExpenses", ClubId),
        budgets = await Db.Q("clubBudgets", ClubId),
    });

    // ---------- announcements ----------
    [HttpGet("announcements")]
    public async Task<IActionResult> Announcements() =>
        Page("leader/announcements", "Club announcements", new { list = await Db.Q("clubAnnouncements", ClubId, ClubId) });

    [HttpPost("announcements")]
    public async Task<IActionResult> AnnouncementsPost()
    {
        var c = new Check(Body).Str("title", "Title", min: 3, max: 150).Str("body", "Message", min: 5, max: 4000);
        if (!c.Ok) return Fail($"{Base}/announcements", c);
        return await Attempt($"{Base}/announcements",
            () => Db.Exec("announcementInsert", Me.Id, ClubId, null, c.S("title"), c.S("body"), "ClubMembers"),
            "The announcement was published to all club members.");
    }
}
