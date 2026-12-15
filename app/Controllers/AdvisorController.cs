// Faculty Advisor functionality.
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

[Guard("Advisor")]
[Route("/advisor")]
public sealed class AdvisorController(Db db) : AppController(db)
{
    [HttpGet("")]
    public async Task<IActionResult> Dashboard() => Page("advisor/dashboard", "Home", new
    {
        clubs = await Db.Q("advisorClubs", Me.Id),
        events = await Db.Q("advisorPendingEvents", Me.Id),
        expenses = await Db.Q("advisorPendingExpenses", Me.Id),
    });

    [HttpGet("clubs/{id:long}")]
    public async Task<IActionResult> Club(long id)
    {
        if (await Db.One("advisorIsClubAdvisor", id, Me.Id) == null) return ErrorPage(403, "Not allowed", "You do not supervise this club.");
        var club = await Db.One("clubDetail", id);
        return Page("advisor/club", club!.Str("Name")!, new
        {
            club,
            members = await Db.Q("clubActiveMembers", id),
            events = await Db.Q("clubEvents", id),
            budgets = await Db.Q("clubBudgets", id),
            notes = await Db.Q("clubNotes", id),
            stats = await Db.One("clubStats", id, id, id, id, id),
        });
    }

    [HttpPost("clubs/{id:long}/notes")]
    public async Task<IActionResult> Note(long id)
    {
        var c = new Check(Body).OneOf("noteType", "Type", C.NoteTypes).Str("content", "Text", min: 5, max: 1000);
        if (!c.Ok) return Fail($"/advisor/clubs/{id}", c);
        return await Attempt($"/advisor/clubs/{id}", () => Db.Exec("noteInsert", Me.Id, id, c.S("noteType"), c.S("content")),
            "Your note was saved. The club leaders can see it on their dashboard.");
    }

    [HttpGet("events")]
    public async Task<IActionResult> Events() => Page("advisor/events", "Event approvals", new
    {
        pending = await Db.Q("advisorPendingEvents", Me.Id),
        decided = await Db.Q("advisorDecidedEvents", Me.Id),
    });

    [HttpPost("events/{id:long}/decide")]
    public async Task<IActionResult> DecideEvent(long id)
    {
        var status = Field("decision") == "approve" ? "Approved" : "Rejected";
        var c = new Check(Body).Str("comment", "Comment", required: status == "Rejected", max: 500);
        if (!c.Ok) return Fail("/advisor/events", c);
        return await Attempt("/advisor/events", async () =>
        {
            var r = await Db.Exec("eventDecide", status, Me.Id, c.S("comment") ?? "Approved.", id);
            if (r.AffectedRows == 0) throw new BusinessRuleException("This proposal was already decided.");
        }, status == "Approved" ? "The event is approved and open for registration." : "The event was rejected.");
    }

    [HttpGet("expenses")]
    public async Task<IActionResult> Expenses() => Page("advisor/expenses", "Expense approvals", new
    {
        pending = await Db.Q("advisorPendingExpenses", Me.Id),
        decided = await Db.Q("advisorDecidedExpenses", Me.Id),
    });

    [HttpPost("expenses/{id:long}/decide")]
    public async Task<IActionResult> DecideExpense(long id)
    {
        var status = Field("decision") == "approve" ? "Approved" : "Rejected";
        var c = new Check(Body).Str("justification", "Justification", min: 3, max: 500);
        if (!c.Ok) return Fail("/advisor/expenses", c);
        return await Attempt("/advisor/expenses", async () =>
        {
            var r = await Db.Exec("expenseDecide", status, Me.Id, c.S("justification"), id);
            if (r.AffectedRows == 0) throw new BusinessRuleException("This request was already decided.");
        }, $"The expense was {status.ToLowerInvariant()}.");
    }

    [HttpGet("reports")]
    public async Task<IActionResult> Reports() => Page("advisor/reports", "Feedback & budgets", new
    {
        feedback = await Db.Q("advisorFeedback", Me.Id),
        budgets = await Db.Q("advisorBudgets", Me.Id),
        clubs = await Db.Q("advisorClubs", Me.Id),
    });
}
