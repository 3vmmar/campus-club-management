# Demo video script (5 minutes max)

**Campus Club & Event Management System. CSAI 202, Team 0001**

The submitted video, `docs/CSAI202_F26_T0001_DemoVideo.mp4` (3 min 20 s, 1366×768, captions on screen, no sound), was recorded automatically with `docs/source/record_demo.js`. The script drives a real browser through every user type on a fresh copy of the sample database. It follows the timeline below, with the captions in place of narration.

To record it again with narration instead, use the timeline below and save the result under the same name.

## Before recording

1. Reload the sample data so the video matches the report. In PowerShell, from the project folder, run:
   `.\database\setup_database.ps1`
2. Run `cd app`, then `dotnet run`.
3. Open `http://localhost:3000` in a browser window at about 1366×860, with the zoom at 100%.
4. Record the screen, and the microphone if you narrate. Windows: Win+Alt+R (Xbox Game Bar) or the Snipping Tool's video mode. OBS also works.
5. Keep a second, private browser window ready so you can switch users quickly.

All sample accounts use the password `Club@2026`. The first admin is `admin` / `Admin@2026`.

| Time | On screen | What to say |
|---|---|---|
| 0:00–0:20 | Login page | "This is our Campus Club and Event Management System for CSAI 202. It is a C# web application, built with ASP.NET Core, on a MySQL database with 17 tables, 15 triggers and 5 views. It has four kinds of users: admin, faculty advisor, club leader and student." |
| 0:20–0:45 | Log in as `admin` / `Admin@2026`. You get the forced password change. Type a weak password once to show the validation, then a valid one. | "Only the first admin is created by the database script. At the first login he must replace the temporary password. Passwords are stored as bcrypt hashes, never in the code." |
| 0:45–1:00 | Log out. Open **Sign up** and submit with a taken username to show the error. | "Students sign up themselves. Every field is validated on the server and in the database." |
| 1:00–1:50 | **Student** `mariam.fawzy`: open the dashboard, then **Browse clubs** (filter by category and sort by activity), a club page with Apply, **Upcoming events** (filter by date and register), a full event (no seats left), a completed event (rate it 5 with a comment), and **My activity** (the points). | "A student finds clubs and events, registers subject to capacity, rates only events she attended, and earns activity points that a database view computes." |
| 1:50–2:45 | **Club leader** `lina.sherif`, Robotics & AI Club: open the leader dashboard, then **Members** (accept an application and assign a role), then **Events → New event** (propose one). On an approved event, request a venue, record attendance on a past event, and submit an expense. | "A club leader manages members and board roles, proposes events, books venues (venues already taken at that time are marked) and requests money from the club budget. The database allows only one President per club." |
| 2:45–3:25 | **Faculty advisor** `dr.ahmed.samir`: open the dashboard, approve the event just proposed, then on **Expenses** approve one with a justification and show the over-budget flag. On a club page, write a warning note. | "The advisor approves events and expenses only for the clubs he supervises. A trigger guarantees that approved expenses never exceed the club's budget." |
| 3:25–4:30 | **Admin** `mona.hassan`: open the dashboard, approve a pending club request (the founder becomes President), and assign an advisor. On **Budgets**, allocate, then try to go below the amount already spent (refused). On **Venue requests**, confirm one and show a conflict and an override. **Users**: create a faculty advisor. | "The student affairs office approves clubs, allocates budgets, manages venues and resolves booking conflicts. Accounts are deactivated, never deleted." |
| 4:30–4:50 | **Admin → Reports**: club engagement, events per month, budget allocated vs spent, venue usage, top students. | "Managerial and statistical reports are computed live from the views and can be printed." |
| 4:50–5:00 | Log out | "Thank you." |

## Tips

- Rehearse once. Cut the pauses while editing, or move faster in the student part.
- Don't show the `app\.env` file or any terminal that contains passwords.
- If you go over 5:00, shorten the student part first. The leader, advisor and admin parts carry the most marks.
