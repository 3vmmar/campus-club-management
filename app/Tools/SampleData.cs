/*
 * Generates the sample data for CampusClubDB in two dialects:
 *   database/mysql/02_sample_data.sql
 *   database/sqlserver/02_sample_data.sql
 * Run:  dotnet run -- generate-sample-data [output folder, default: the repository's database folder]
 *
 * The data is deterministic (seeded random generator) and respects every
 * business rule enforced by the triggers: approved events before registration,
 * attendance before feedback, no overlapping confirmed venue bookings,
 * budget ceilings, leaders submit expenses, advisors decide for their clubs.
 *
 * "Today" in the data set is 2026-12-09. Fiscal year = academic year start
 * (September 2026 - August 2027 is FiscalYear 2026).
 * Dates are computed as real instants and written in local time (the data set
 * was produced in Egypt time), so daylight-saving changes are handled the same
 * way on every run.
 *
 * Every sample account uses the test password  Club@2026
 * (the bootstrap admin is created by 01_create_database.sql).
 */
using System.Text;
using CampusClub.Data;
using CampusClub.Infrastructure;

namespace CampusClub.Tools;

public static class SampleData
{
    private const string SamplePassword = "Club@2026";
    private static readonly TimeZoneInfo Zone = FindZone();

    private static TimeZoneInfo FindZone()
    {
        // the data set is defined in Egypt time; fall back to the machine zone if it is unknown
        try { return TimeZoneInfo.FindSystemTimeZoneById("Egypt Standard Time"); } catch { }
        try { return TimeZoneInfo.FindSystemTimeZoneById("Africa/Cairo"); } catch { }
        return TimeZoneInfo.Local;
    }

    // ---------- deterministic random (mulberry32) ----------
    private static int _seed = 20261209;
    private static double Rnd()
    {
        unchecked
        {
            _seed += 0x6D2B79F5;
            int t = (_seed ^ (int)((uint)_seed >> 15)) * (1 | _seed);
            t = (t + (t ^ (int)((uint)t >> 7)) * (61 | t)) ^ t;
            return (uint)(t ^ (int)((uint)t >> 14)) / 4294967296.0;
        }
    }
    private static int Ri(int a, int b) => a + (int)Math.Floor(Rnd() * (b - a + 1));
    private static T Pick<T>(IList<T> arr) => arr[(int)Math.Floor(Rnd() * arr.Count)];
    private static List<T> Shuffle<T>(IEnumerable<T> src)
    {
        var a = src.ToList();
        for (var i = a.Count - 1; i > 0; i--) { var j = (int)Math.Floor(Rnd() * (i + 1)); (a[i], a[j]) = (a[j], a[i]); }
        return a;
    }
    private static long JsRound(double x) => (long)Math.Floor(x + 0.5);

    // ---------- time: instants in UTC, shown in local time ----------
    private static DateTime Local(int y, int mo, int d, int h = 0, int mi = 0)
    {
        var t = new DateTime(y, mo, d, h, mi, 0, DateTimeKind.Unspecified);
        if (Zone.IsInvalidTime(t)) t = t.AddHours(1);
        var offset = Zone.IsAmbiguousTime(t) ? Zone.GetAmbiguousTimeOffsets(t).Max() : Zone.GetUtcOffset(t);
        return DateTime.SpecifyKind(t - offset, DateTimeKind.Utc);
    }
    private static DateTime Parse(string s) // "yyyy-MM-dd HH:mm:ss" or "yyyy-MM-ddTHH:mm:ss" in local time
    {
        var p = s.Replace('T', ' ').Split(' ', '-', ':');
        return Local(int.Parse(p[0]), int.Parse(p[1]), int.Parse(p[2]), int.Parse(p[3]), int.Parse(p[4]));
    }
    private static DateTime Show(DateTime utc) => TimeZoneInfo.ConvertTimeFromUtc(utc, Zone);
    private static string Pad(int n) => n.ToString("00");
    private static string Dt(DateTime d) { var l = Show(d); return $"{l.Year}-{Pad(l.Month)}-{Pad(l.Day)} {Pad(l.Hour)}:{Pad(l.Minute)}:00"; }
    private static string DOnly(DateTime d) { var l = Show(d); return $"{l.Year}-{Pad(l.Month)}-{Pad(l.Day)}"; }
    private static DateTime AddMin(DateTime d, int m) => d.AddMinutes(m);
    private static DateTime AddDays(DateTime d, int n) => d.AddDays(n);
    private static int FiscalYear(DateTime d) { var l = Show(d); return l.Month >= 9 ? l.Year : l.Year - 1; }

    private sealed class Rec : Dictionary<string, object?>
    {
        public long L(string k) => Convert.ToInt64(this[k]);
        public string? S(string k) => this[k]?.ToString();
    }
    private sealed class Ev
    {
        public long ClubID; public string Title = ""; public string Category = ""; public long Capacity;
        public DateTime StartDateTime, EndDateTime; public long EventID; public string? FinalStatus; public string? InsertStatus;
        public long CreatedByStudentID; public string CreatedAt = ""; public string Description = ""; public long ExpectedAttendance;
        public long? ApprovedByAdvisorID; public string? ApprovalDecisionDate; public string? ApprovalComment;
        public Rec Row() => new()
        {
            ["EventID"] = EventID, ["ClubID"] = ClubID, ["CreatedByStudentID"] = CreatedByStudentID, ["Title"] = Title, ["Description"] = Description,
            ["Category"] = Category, ["StartDateTime"] = Dt(StartDateTime), ["EndDateTime"] = Dt(EndDateTime), ["ExpectedAttendance"] = ExpectedAttendance,
            ["Capacity"] = Capacity, ["Status"] = InsertStatus, ["CreatedAt"] = CreatedAt, ["ApprovedByAdvisorID"] = ApprovedByAdvisorID,
            ["ApprovalDecisionDate"] = ApprovalDecisionDate, ["ApprovalComment"] = ApprovalComment,
        };
    }

    public static void Run(string? outRoot)
    {
        _seed = 20261209;
        var TODAY = Local(2026, 12, 9, 9, 0);
        var hash = BCrypt.Net.BCrypt.HashPassword(SamplePassword, 10);

        // ---------- people ----------
        var users = new List<Rec>(); var students = new List<Rec>(); var admins = new List<Rec>(); var advisors = new List<Rec>();
        long nextUser = 2; // UserID 1 = bootstrap admin (created by the create script)
        Rec AddUser(string first, string last, string type, string username, string created)
        {
            var u = new Rec { ["UserID"] = nextUser++, ["Username"] = username, ["FirstName"] = first, ["LastName"] = last, ["Email"] = $"{username}@example.edu" };
            u["Phone"] = $"01{Ri(0, 2)}{Ri(10000000, 99999999)}";
            u["UserType"] = type; u["CreatedAt"] = created;
            users.Add(u); return u;
        }
        foreach (var (f, l, pos, off) in new[] { ("Mona", "Hassan", "Student Activities Officer", "Student Affairs, Room 104"), ("Karim", "Fathy", "Venue & Events Coordinator", "Student Affairs, Room 108") })
        {
            var u = AddUser(f, l, "Admin", $"{f}.{l}".ToLowerInvariant(), "2026-08-20 10:00:00");
            admins.Add(new Rec { ["UserID"] = u["UserID"], ["Position"] = pos, ["Office"] = off, ["CreatedByAdminID"] = 1L });
        }
        var advisorSeed = new[] {
            ("Ahmed", "Samir", "Associate Professor", "Computer Science & AI"), ("Nour", "Mahmoud", "Professor", "Physics"),
            ("Heba", "Mostafa", "Assistant Professor", "Biomedical Sciences"), ("Tarek", "Youssef", "Associate Professor", "Engineering"),
            ("Salma", "Ibrahim", "Assistant Professor", "Humanities"), ("Omar", "Khaled", "Lecturer", "Business") };
        for (var i = 0; i < advisorSeed.Length; i++)
        {
            var (f, l, title, dept) = advisorSeed[i];
            var u = AddUser(f, l, "Advisor", $"dr.{f}.{l}".ToLowerInvariant(), "2026-08-25 11:00:00");
            var building = Pick(new[] { "A", "B", "C" });
            advisors.Add(new Rec { ["UserID"] = u["UserID"], ["StaffNumber"] = $"FAC-{1001 + i}", ["Title"] = title, ["Department"] = dept, ["OfficeLocation"] = $"Academic Building {building}, Office {Ri(201, 340)}" });
        }
        string[] firstNames = ["Youssef", "Mariam", "Omar", "Salma", "Ahmed", "Nour", "Mohamed", "Farida", "Ali", "Habiba",
            "Hassan", "Laila", "Mostafa", "Jana", "Khaled", "Malak", "Ziad", "Rana", "Adham", "Yara",
            "Seif", "Hana", "Amr", "Dina", "Karim", "Reem", "Tamer", "Lina", "Marwan", "Aya",
            "Hazem", "Nada", "Ibrahim", "Sara", "Mahmoud", "Noha", "Abdelrahman", "Menna", "Fady", "Rawan"];
        string[] lastNames = ["Adel", "Fawzy", "Nabil", "Saeed", "Hamdy", "Gaber", "Ragab", "Sherif", "Kamal", "Lotfy",
            "Mansour", "Zaki", "Shawky", "Fouad", "Helmy", "Taha", "Wahba", "Attia", "Barakat", "Soliman"];
        string[] majors = ["Computer Science & AI", "Biomedical Sciences", "Nanotechnology", "Physics of Universe",
            "Renewable Energy Engineering", "Aerospace Engineering", "Communications & Information Eng.", "Business Analytics"];
        for (var i = 0; i < firstNames.Length; i++)
        {
            var f = firstNames[i]; var l = lastNames[i % lastNames.Length];
            var year = Ri(1, 4); var enrollYear = 2026 - year + 1;
            var d = Ri(1, 14); var h = Ri(9, 20); var mi = Ri(0, 59);
            var u = AddUser(f, l, "Student", $"{f}.{l}".ToLowerInvariant(), $"2026-09-{Pad(d)} {Pad(h)}:{Pad(mi)}:00");
            students.Add(new Rec { ["UserID"] = u["UserID"], ["StudentNumber"] = $"{enrollYear}0{(1000 + i * 37).ToString().PadLeft(4, '0')}",
                ["Major"] = Pick(majors), ["AcademicYear"] = (long)year, ["EnrollmentDate"] = $"{enrollYear}-09-01" });
        }
        var S = students.Select(s => s.L("UserID")).ToList();
        var adv = advisors.Select(a => a.L("UserID")).ToList();

        // ---------- clubs ----------
        var clubSeed = new (string, string, string, string?)[] {
            ("Robotics & AI Club", "Technical", "Builds robots and AI projects; weekly build nights and an annual robotics competition.", "Mondays 17:00, Lab 2"),
            ("Competitive Programming Club", "Technical", "Training for ICPC-style contests with weekly problem-solving sessions.", "Wednesdays 16:00"),
            ("Debate Society", "Academic", "British Parliamentary debate practice and inter-university tournaments.", "Tuesdays 18:00"),
            ("Astronomy Club", "Academic", "Stargazing nights, telescope sessions and talks on astrophysics.", "Thursdays 19:00"),
            ("Photography Club", "Arts", "Photo walks, editing workshops and an end-of-term exhibition.", "Sundays 15:00"),
            ("Music Ensemble", "Arts", "Student musicians rehearsing for campus concerts.", "Saturdays 14:00"),
            ("Football Club", "Sports", "Five-a-side training and the inter-school football league.", "Mondays & Thursdays 18:00"),
            ("Chess Club", "Social", "Casual games, rapid tournaments and chess strategy lessons.", "Wednesdays 18:00"),
            ("Volunteering Circle", "Volunteering", "Community service projects and charity drives in 6th of October City.", "Fridays 10:00"),
            ("Entrepreneurship Club", "Other", "Startup talks, pitch nights and founder mentoring.", "Tuesdays 17:00"),
            ("Model United Nations", "Cultural", "MUN training, resolution writing and the campus MUN conference.", "Sundays 17:00"),
            ("Biotech Research Club", "Academic", "Journal club and hands-on lab skills for biotech students.", "Thursdays 16:00"),
            ("Gaming Club", "Social", "Esports teams and game-night socials.", "Fridays 18:00"),
            ("Film Society", "Arts", "Weekly screenings and discussions of classic and modern films.", "Thursdays 20:00"),
            ("Hiking & Outdoors Club", "Sports", "Weekend hikes and desert camping trips.", "Saturdays 08:00"),
            ("Crypto Trading Club", "Other", "Discussion group on cryptocurrency trading strategies.", null) };
        var clubs = new List<Rec>();
        for (var i = 0; i < clubSeed.Length; i++)
        {
            var (name, cat, desc, sched) = clubSeed[i]; var id = i + 1;
            var status = "Active";
            if (id is 14 or 15) status = "Pending";
            if (id == 16) status = "Rejected";
            var decided = status is "Active" or "Rejected";
            var email = System.Text.RegularExpressions.Regex.Replace(name.ToLowerInvariant(), "[^a-z]+", ".").Trim('.');
            clubs.Add(new Rec
            {
                ["ClubID"] = (long)id, ["Name"] = name, ["Category"] = cat, ["Description"] = desc, ["MeetingSchedule"] = sched,
                ["ContactEmail"] = email + "@example.edu", ["Status"] = status,
                ["RequestDate"] = id <= 13 ? $"2026-09-{Pad(1 + i % 10)}" : $"2026-11-{Pad(20 + i - 13)}",
                ["FounderStudentID"] = S[i * 3 % S.Count],
                ["ApprovedByAdminID"] = decided ? (id % 2 == 1 ? 1L : 2L) : null,
                ["ApprovalDecisionDate"] = decided ? (id <= 13 ? $"2026-09-{Pad(12 + i % 10)}" : "2026-12-01") : null,
                ["AdvisorID"] = id <= 13 ? adv[i % adv.Count] : null,
                ["AdvisorAssignedDate"] = id <= 13 ? $"2026-09-{Pad(14 + i % 10)}" : null,
            });
        }
        var activeClubs = clubs.Where(c => c.L("ClubID") <= 13).ToList(); // 13 = Gaming, suspended at the end
        var clubById = clubs.ToDictionary(c => c.L("ClubID"));

        // ---------- memberships ----------
        var memberships = new List<Rec>();
        var leaders = new SortedDictionary<long, List<long>>();
        var presidents = Shuffle(S).Take(activeClubs.Count).ToList();
        for (var i = 0; i < activeClubs.Count; i++)
        {
            var c = activeClubs[i]; var cid = c.L("ClubID");
            var pres = presidents[i];
            var pool = Shuffle(S.Where(s => s != pres));
            var count = Ri(9, 14);
            var chosen = new List<long> { pres }; chosen.AddRange(pool.Take(count));
            string[] roles = ["President", "VicePresident", "Treasurer", "Secretary"];
            leaders[cid] = [];
            for (var k = 0; k < chosen.Count; k++)
            {
                var sid = chosen[k];
                var app = AddDays(Parse($"{c.S("ApprovalDecisionDate")}T10:00:00"), Ri(0, 20));
                var status = "Active"; var role = "Member"; string? join = DOnly(AddDays(app, Ri(1, 5)));
                if (k < 3) { role = roles[k == 0 ? 0 : (k == 1 ? 2 : 3)]; leaders[cid].Add(sid); }
                else if (k >= chosen.Count - 2) { status = Pick(new[] { "Pending", "Pending", "Withdrawn", "Rejected" }); join = status == "Withdrawn" ? join : null; }
                memberships.Add(new Rec { ["StudentID"] = sid, ["ClubID"] = cid, ["Role"] = role, ["Status"] = status, ["ApplicationDate"] = DOnly(app), ["JoinDate"] = join });
            }
        }

        // ---------- venues ----------
        var venueSeed = new (string, string, string, string?, long, string[])[] {
            ("Main Auditorium", "Auditorium", "Academic Building A", null, 400, ["Projector", "Sound System", "Stage Lighting", "Air Conditioning", "Wheelchair Access"]),
            ("Multipurpose Hall", "Hall", "Student Center", null, 200, ["Sound System", "Projector", "Air Conditioning"]),
            ("Lecture Hall A", "Hall", "Academic Building B", "B-001", 150, ["Projector", "Whiteboard", "Air Conditioning"]),
            ("Lecture Hall B", "Hall", "Academic Building B", "B-002", 120, ["Projector", "Whiteboard"]),
            ("Open Air Theater", "Outdoor", "Central Plaza", null, 250, ["Sound System", "Stage Lighting"]),
            ("Sports Field", "Outdoor", "Sports Complex", null, 300, ["Floodlights"]),
            ("Computer Lab 2", "Lab", "Academic Building C", "C-210", 30, ["Computers", "Projector", "Wi-Fi"]),
            ("Physics Lab", "Lab", "Science Building", "S-120", 25, ["Lab Benches", "Projector"]),
            ("Classroom S-101", "Classroom", "Science Building", "S-101", 40, ["Whiteboard", "Projector"]),
            ("Classroom S-205", "Classroom", "Science Building", "S-205", 35, ["Whiteboard"]),
            ("Conference Room 1", "Classroom", "Student Center", "SC-12", 20, ["Screen", "Wi-Fi", "Air Conditioning"]),
            ("Old Seminar Room", "Classroom", "Academic Building A", "A-015", 30, ["Whiteboard"]) };
        var venues = venueSeed.Select((v, i) => (Id: (long)(i + 1), v.Item1, v.Item2, v.Item3, v.Item4, Capacity: v.Item5, Active: i != 11, Facilities: v.Item6)).ToList();

        // ---------- events ----------
        var eventIdeas = new SortedDictionary<long, (string, string, long)[]>
        {
            [1] = [("Intro to ROS Workshop", "Workshop", 30), ("Line-Follower Robot Competition", "Competition", 120), ("Computer Vision in Robotics", "Talk", 100), ("Robot Build Night", "Meeting", 25)],
            [2] = [("Weekly Contest Training #5", "Workshop", 30), ("Campus Programming Contest", "Competition", 100), ("Dynamic Programming Masterclass", "Talk", 40)],
            [3] = [("Novice Debate Workshop", "Workshop", 40), ("Inter-University Debate Open", "Competition", 150), ("Public Speaking Clinic", "Workshop", 35)],
            [4] = [("Stargazing Night: Geminids", "Social", 200), ("Black Holes Explained", "Talk", 120), ("Telescope Basics", "Workshop", 25)],
            [5] = [("Campus Photo Walk", "Trip", 35), ("Lightroom Editing Workshop", "Workshop", 30), ("Term Photo Exhibition", "Social", 150)],
            [6] = [("Autumn Acoustic Night", "Social", 200), ("Winter Concert", "Social", 380), ("Open Rehearsal", "Meeting", 35)],
            [7] = [("Five-a-Side Tournament", "Competition", 120), ("Fitness & Conditioning Session", "Workshop", 40), ("Inter-School League Final", "Competition", 250)],
            [8] = [("Rapid Chess Tournament", "Competition", 40), ("Openings Strategy Lesson", "Workshop", 20), ("Simultaneous Exhibition", "Social", 35)],
            [9] = [("Winter Clothes Drive", "Social", 120), ("Orphanage Visit", "Trip", 25), ("Blood Donation Day", "Social", 150)],
            [10] = [("Startup Pitch Night", "Competition", 120), ("From Idea to MVP", "Talk", 100), ("Founder Fireside Chat", "Talk", 150)],
            [11] = [("MUN Delegate Training", "Workshop", 40), ("Campus MUN Conference", "Competition", 200)],
            [12] = [("CRISPR Journal Club", "Meeting", 20), ("Lab Skills: PCR Basics", "Workshop", 25), ("Biotech Careers Panel", "Talk", 120)],
            [13] = [("Esports Qualifier", "Competition", 30), ("Retro Game Night", "Social", 35)],
        };
        // date plan: past events Sep 20 - Dec 6, upcoming Dec 12 - Jan 25
        long nextEvent = 1;
        var slotStarts = new List<DateTime>();
        for (var d = Local(2026, 9, 20); d < Local(2027, 1, 26); d = AddDays(d, 1)) slotStarts.Add(d);
        var events = new List<Ev>();
        foreach (var (cid, list) in eventIdeas)
            foreach (var (title, cat, cap) in list) events.Add(new Ev { ClubID = cid, Title = title, Category = cat, Capacity = cap });
        // assign dates and statuses
        var ordered = Shuffle(events);
        for (var idx = 0; idx < ordered.Count; idx++)
        {
            var e = ordered[idx];
            var frac = (double)idx / ordered.Count;
            var day = Show(slotStarts[Math.Min(slotStarts.Count - 1, (int)Math.Floor(frac * slotStarts.Count) + Ri(0, 2))]);
            var startHour = Pick(new[] { 10, 12, 14, 16, 17, 18 });
            e.StartDateTime = Local(day.Year, day.Month, day.Day, startHour, Pick(new[] { 0, 30 }));
            e.EndDateTime = AddMin(e.StartDateTime, Pick(new[] { 90, 120, 120, 180 }));
        }
        ordered = ordered.OrderBy(e => e.StartDateTime).ToList(); // stable, like Array.prototype.sort
        foreach (var e in ordered) e.EventID = nextEvent++;
        var pastEvents = ordered.Where(e => e.EndDateTime < TODAY).ToList();
        var futureEvents = ordered.Where(e => e.StartDateTime > TODAY).ToList();
        for (var i = 0; i < pastEvents.Count; i++)
        {
            var e = pastEvents[i];
            e.FinalStatus = "Completed";
            if (i % 11 == 5) e.FinalStatus = "Cancelled";
            if (i % 13 == 7) e.FinalStatus = "Rejected";
        }
        for (var i = 0; i < futureEvents.Count; i++)
        {
            var e = futureEvents[i];
            e.FinalStatus = i % 3 == 2 ? "Proposed" : "Approved";
            if (i == futureEvents.Count - 1) e.FinalStatus = "Rejected";
        }
        // the Gaming club (13) is suspended: none of its events are after the suspension
        foreach (var e in ordered) if (e.ClubID == 13 && e.StartDateTime > TODAY) e.FinalStatus = "Rejected";
        foreach (var e in ordered)
        {
            var c = clubById[e.ClubID];
            e.CreatedByStudentID = leaders[e.ClubID][0];
            e.CreatedAt = Dt(AddDays(e.StartDateTime, -Ri(14, 30)));
            e.Description = $"{e.Title} organized by the {c.S("Name")}. Open to all students; registration is required.";
            e.ExpectedAttendance = JsRound(e.Capacity * (0.6 + Rnd() * 0.3));
            // insert status: events that will be Completed/Cancelled must be Approved first
            e.InsertStatus = e.FinalStatus is "Completed" or "Cancelled" ? "Approved" : e.FinalStatus;
            if (e.FinalStatus != "Proposed")
            {
                e.ApprovedByAdvisorID = (long?)c["AdvisorID"];
                e.ApprovalDecisionDate = Dt(AddDays(Parse(e.CreatedAt), Ri(1, 4)));
                e.ApprovalComment = e.FinalStatus == "Rejected"
                    ? Pick(new[] { "Clashes with the midterm exam week.", "Budget plan is missing; please resubmit with details.", "Please merge with the similar event already approved." })
                    : Pick(new[] { "Approved.", "Approved - please share the agenda with members.", "Approved, good initiative.", "Approved; keep attendance records." });
            }
        }
        // one small, already-full upcoming event to demonstrate the capacity rule
        var fullEvent = futureEvents.FirstOrDefault(e => e.FinalStatus == "Approved" && e.Capacity <= 30);
        if (fullEvent != null) { fullEvent.Capacity = 12; fullEvent.ExpectedAttendance = 12; }

        // ---------- venue bookings ----------
        var bookings = new List<Rec>();
        long nextBooking = 1;
        var confirmedByVenue = new Dictionary<long, List<(DateTime A, DateTime B)>>();
        bool VenueFree(long vid, DateTime s, DateTime e) => !(confirmedByVenue.TryGetValue(vid, out var l) && l.Any(x => s < x.B && x.A < e));
        foreach (var e in ordered)
        {
            if (e.FinalStatus == "Rejected") continue;
            var s = AddMin(e.StartDateTime, -30); var en = AddMin(e.EndDateTime, 30);
            var candidates = venues.Where(v => v.Active && v.Capacity >= e.Capacity).OrderBy(v => v.Capacity).ToList();
            var v = candidates[0];
            foreach (var x in candidates) if (VenueFree(x.Id, s, en)) { v = x; break; }
            var requestedAt = Dt(AddDays(e.StartDateTime, -Ri(7, 12)));
            var status = "Confirmed";
            if (e.FinalStatus == "Proposed") status = "Requested";
            if (e.FinalStatus == "Cancelled") status = "Cancelled";
            // a few rejected requests first (e.g. the requested room was too big / taken)
            if (e.EventID % 9 == 4 && status == "Confirmed")
            {
                var alt = candidates[^1];
                bookings.Add(new Rec { ["BookingID"] = nextBooking++, ["EventID"] = e.EventID, ["VenueID"] = alt.Id, ["RequestedByStudentID"] = e.CreatedByStudentID,
                    ["StartTime"] = Dt(s), ["EndTime"] = Dt(en), ["Status"] = "Rejected", ["RequestedAt"] = requestedAt, ["HandledByAdminID"] = 3L,
                    ["HandledAt"] = Dt(AddDays(Parse(requestedAt), 1)), ["AdminNote"] = "Venue is larger than needed; please request a smaller room." });
            }
            var handled = status is "Confirmed" or "Cancelled";
            var b = new Rec { ["BookingID"] = nextBooking++, ["EventID"] = e.EventID, ["VenueID"] = v.Id, ["RequestedByStudentID"] = e.CreatedByStudentID,
                ["StartTime"] = Dt(s), ["EndTime"] = Dt(en), ["Status"] = status, ["RequestedAt"] = requestedAt };
            b["HandledByAdminID"] = handled ? (long)Pick(new[] { 2, 3 }) : null;
            b["HandledAt"] = handled ? Dt(AddDays(Parse(requestedAt), Ri(1, 2))) : null;
            b["AdminNote"] = handled ? (status == "Cancelled" ? "Event cancelled by the club." : "Confirmed.") : null;
            bookings.Add(b);
            if (status == "Confirmed")
            {
                if (!confirmedByVenue.TryGetValue(v.Id, out var l)) confirmedByVenue[v.Id] = l = [];
                l.Add((s, en));
            }
        }

        // ---------- registrations, attendance, feedback ----------
        var registrations = new List<Rec>(); var cancelledRegs = new List<Rec>();
        var feedback = new List<Rec>();
        string?[] comments = ["Very well organized.", "Learned a lot, thanks!", "Great speakers.", "The room was too crowded.",
            "Would love a follow-up session.", "Started late but content was good.", "Excellent event.", "Fun and useful.",
            "Needed more hands-on time.", "Good atmosphere.", null, null];
        foreach (var e in ordered)
        {
            if (e.FinalStatus is not ("Completed" or "Cancelled" or "Approved")) continue;
            var max = Math.Min(e.Capacity, S.Count);
            var n = e == fullEvent ? e.Capacity : JsRound(max * (0.35 + Rnd() * 0.5));
            if (e.FinalStatus == "Approved" && e != fullEvent) n = JsRound(n * 0.6);
            var members = Shuffle(memberships.Where(m => m.L("ClubID") == e.ClubID && m.S("Status") == "Active").Select(m => m.L("StudentID")));
            var others = Shuffle(S.Where(s => !members.Contains(s)));
            var regs = members.Concat(others).Take((int)n).ToList();
            foreach (var sid in regs)
            {
                var r = new Rec { ["StudentID"] = sid, ["EventID"] = e.EventID, ["RegisteredAt"] = Dt(AddDays(e.StartDateTime, -Ri(1, 10))), ["Status"] = "Registered", ["AttendanceStatus"] = "Pending" };
                var cancelled = false;
                if (e.FinalStatus == "Completed")
                {
                    if (Rnd() < 0.08) cancelled = true;
                    else r["AttendanceStatus"] = Rnd() < 0.78 ? "Attended" : "Absent";
                }
                if (e.FinalStatus == "Approved" && e != fullEvent && Rnd() < 0.1) cancelled = true;
                registrations.Add(r);
                if (cancelled) cancelledRegs.Add(r);
                if (r.S("AttendanceStatus") == "Attended" && Rnd() < 0.6)
                {
                    var @base = Ri(3, 5);
                    var rating = Rnd() < 0.12 ? Ri(1, 2) : @base;
                    var comment = Pick(comments);
                    feedback.Add(new Rec { ["StudentID"] = sid, ["EventID"] = e.EventID, ["Rating"] = (long)rating, ["Comment"] = comment, ["SubmittedAt"] = Dt(AddDays(e.EndDateTime, Ri(0, 3))) });
                }
            }
        }

        // ---------- budgets & expenses ----------
        var budgets = new List<Rec>(); var expenses = new List<Rec>();
        long nextExpense = 1;
        foreach (var c in activeClubs)
        {
            var amount = Ri(8, 30) * 1000L;
            budgets.Add(new Rec { ["ClubID"] = c["ClubID"], ["FiscalYear"] = 2026L, ["AllocatedAmount"] = amount, ["AllocatedByAdminID"] = (long)Pick(new[] { 1, 2 }),
                ["AllocationDate"] = "2026-09-25", ["LastAdjustedAt"] = null, ["Notes"] = "Annual allocation for 2026/2027." });
            if (c.L("ClubID") <= 6) budgets.Add(new Rec { ["ClubID"] = c["ClubID"], ["FiscalYear"] = 2025L, ["AllocatedAmount"] = Ri(6, 20) * 1000L, ["AllocatedByAdminID"] = 1L,
                ["AllocationDate"] = "2025-09-28", ["LastAdjustedAt"] = null, ["Notes"] = "Annual allocation for 2025/2026." });
        }
        budgets.First(b => b.L("ClubID") == 1 && b.L("FiscalYear") == 2026)["LastAdjustedAt"] = "2026-11-15 12:00:00";
        var expenseCats = new Dictionary<string, string[]> {
            ["Workshop"] = ["Printing", "Equipment", "Catering"], ["Talk"] = ["Catering", "Marketing", "Printing"],
            ["Competition"] = ["Prizes", "Catering", "Printing"], ["Social"] = ["Catering", "Marketing", "Equipment"], ["Trip"] = ["Transport", "Catering"],
            ["Meeting"] = ["Catering", "Printing"], ["Other"] = ["Other"] };
        var spent = new Dictionary<string, long>();
        foreach (var e in ordered)
        {
            if (e.FinalStatus is not ("Completed" or "Approved")) continue;
            var b = budgets.FirstOrDefault(x => x.L("ClubID") == e.ClubID && x.L("FiscalYear") == FiscalYear(e.StartDateTime));
            if (b == null) continue;
            var cats = expenseCats[e.Category];
            var count = e.Capacity >= 100 ? 2 : 1;
            for (var k = 0; k < count; k++)
            {
                var cat = cats[k % cats.Length];
                var amount = Ri(4, 40) * 50L;
                var submitter = leaders[e.ClubID][k % leaders[e.ClubID].Count];
                var submitted = AddDays(e.StartDateTime, -Ri(5, 12));
                var status = e.FinalStatus == "Completed" ? (Rnd() < 0.85 ? "Approved" : "Rejected") : Pick(new[] { "Pending", "Pending", "Approved" });
                var key = $"{b["ClubID"]}-{b["FiscalYear"]}";
                if (status == "Approved" && spent.GetValueOrDefault(key) + amount > b.L("AllocatedAmount")) status = "Rejected";
                if (status == "Approved") spent[key] = spent.GetValueOrDefault(key) + amount;
                var decided = status != "Pending";
                var x = new Rec { ["ExpenseID"] = nextExpense++, ["EventID"] = e.EventID, ["ClubID"] = e.ClubID, ["FiscalYear"] = b["FiscalYear"],
                    ["SubmittedByStudentID"] = submitter, ["Amount"] = amount, ["Category"] = cat,
                    ["Description"] = $"{cat} for \"{e.Title}\"", ["SubmittedAt"] = Dt(submitted), ["Status"] = status,
                    ["ReviewedByAdvisorID"] = decided ? clubById[e.ClubID]["AdvisorID"] : null };
                x["DecisionDate"] = decided ? Dt(AddDays(submitted, Ri(1, 3))) : null;
                x["Justification"] = decided ? (status == "Approved" ? Pick(new[] { "Reasonable cost.", "Approved within budget.", "Quotation attached; approved." })
                    : Pick(new[] { "Amount too high for the expected attendance.", "Please get a second quotation.", "Not an eligible expense category." })) : null;
                expenses.Add(x);
            }
        }

        // ---------- announcements & reads ----------
        var announcements = new List<Rec>(); var reads = new List<Rec>();
        long nextAnn = 1;
        void AddAnn(long author, string audience, long? clubId, long? eventId, string title, string body, string when) =>
            announcements.Add(new Rec { ["AnnouncementID"] = nextAnn++, ["AuthorUserID"] = author, ["ClubID"] = clubId, ["EventID"] = eventId, ["Title"] = title, ["Body"] = body, ["Audience"] = audience, ["PublishedAt"] = when });
        AddAnn(1, "Everyone", null, null, "Welcome to the new club management system", "All club activities for 2026/2027 are now managed through this system: memberships, events, venue bookings and budgets.", "2026-09-10 09:00:00");
        AddAnn(2, "AllStudents", null, null, "Club fair on September 22", "Meet all active clubs at the Central Plaza on Tuesday, September 22, from 12:00 to 16:00.", "2026-09-15 10:30:00");
        AddAnn(2, "AllClubLeaders", null, null, "Budget requests deadline", "Club leaders: submit all expense requests for autumn events at least 5 days before the event date.", "2026-09-26 11:00:00");
        AddAnn(3, "AllClubLeaders", null, null, "Venue booking rules", "Venue requests must cover the full event time including set-up. The Old Seminar Room is retired and can no longer be booked.", "2026-10-02 09:30:00");
        AddAnn(1, "AllStudents", null, null, "Final exams: no events in the exam weeks", "No club events will be approved during the final exam period (January 3 - January 15).", "2026-11-20 13:00:00");
        AddAnn(2, "Everyone", null, null, "Activity points now visible", "Students can now see their activity points from event attendance, feedback and board roles on the My activity page.", "2026-11-28 15:00:00");
        for (var i = 0; i < activeClubs.Count; i++)
        {
            var c = activeClubs[i]; var cid = c.L("ClubID");
            var pres = leaders[cid][0];
            AddAnn(pres, "ClubMembers", cid, null, $"{c.S("Name")}: first meeting", $"Welcome to the {c.S("Name")}! Our first general meeting is next week ({c.S("MeetingSchedule")}).", $"2026-09-{Pad(20 + i % 9)} 18:00:00");
            if (i % 2 == 0) AddAnn(pres, "ClubMembers", cid, null, $"{c.S("Name")}: board elections results", "Thank you for voting. The new board for this year is now listed on the club page.", $"2026-10-{Pad(5 + i)} 19:00:00");
        }
        foreach (var e in ordered.Where(e => e.FinalStatus == "Cancelled"))
            AddAnn(e.CreatedByStudentID, "EventRegistrants", null, e.EventID, $"Cancelled: {e.Title}", $"Unfortunately \"{e.Title}\" has been cancelled. We apologise for the inconvenience.", Dt(AddDays(e.StartDateTime, -2)));
        foreach (var e in ordered.Where(e => e.FinalStatus == "Approved").Take(3))
            AddAnn(e.CreatedByStudentID, "EventRegistrants", null, e.EventID, $"Reminder: {e.Title}", $"A reminder that \"{e.Title}\" takes place on {DOnly(e.StartDateTime)}. Please arrive 10 minutes early.", Dt(AddDays(TODAY, -1)));
        var readSet = new HashSet<string>();
        foreach (var a in announcements)
        {
            var aud = a.S("Audience");
            IEnumerable<long> audience =
                aud is "Everyone" or "AllStudents" ? S
                : aud == "AllClubLeaders" ? leaders.Values.SelectMany(x => x).Distinct()
                : aud == "ClubMembers" ? memberships.Where(m => m.L("ClubID") == (long?)a["ClubID"] && m.S("Status") == "Active").Select(m => m.L("StudentID"))
                : registrations.Where(r => r.L("EventID") == (long?)a["EventID"]).Select(r => r.L("StudentID"));
            foreach (var sid in audience.ToList())
            {
                var key = $"{sid}-{a["AnnouncementID"]}";
                if (Rnd() < 0.45 && !readSet.Contains(key))
                {
                    readSet.Add(key);
                    reads.Add(new Rec { ["StudentID"] = sid, ["AnnouncementID"] = a["AnnouncementID"], ["ReadAt"] = Dt(AddMin(Parse(a.S("PublishedAt")!), Ri(30, 4000))) });
                }
            }
        }

        // ---------- advisor notes ----------
        var notes = new List<Rec>();
        long nextNote = 1;
        var noteTexts = new Dictionary<string, string[]> {
            ["Note"] = ["Please send me the agenda one week before each event.", "Remember to record attendance right after every event.", "Good progress on the membership drive this month."],
            ["Remark"] = ["Attendance at the last two events was below 60% of registrations; consider reminders.", "Feedback ratings are excellent, keep it up.", "Budget usage is on track for the term."],
            ["Warning"] = ["Two expense requests were submitted after the event date. This must not happen again.", "The club held an unapproved gathering in a booked room. Next time the club may be suspended."] };
        for (var i = 0; i < activeClubs.Count; i++)
        {
            var c = activeClubs[i];
            var k = i % 3 == 0 ? 2 : 1;
            for (var j = 0; j < k; j++)
            {
                var type = j == 0 ? Pick(new[] { "Note", "Remark" }) : "Remark";
                notes.Add(new Rec { ["NoteID"] = nextNote++, ["AdvisorID"] = c["AdvisorID"], ["ClubID"] = c["ClubID"], ["NoteType"] = type, ["Content"] = Pick(noteTexts[type]), ["CreatedAt"] = $"2026-{Pad(10 + j % 2)}-{Pad(5 + i)} 12:00:00" });
            }
        }
        long[] warned = [13, 7];
        for (var i = 0; i < warned.Length; i++)
            notes.Add(new Rec { ["NoteID"] = nextNote++, ["AdvisorID"] = clubById[warned[i]]["AdvisorID"], ["ClubID"] = warned[i], ["NoteType"] = "Warning", ["Content"] = noteTexts["Warning"][i], ["CreatedAt"] = $"2026-11-{Pad(10 + i * 5)} 10:00:00" });

        // =====================================================================
        // SQL output
        // =====================================================================
        static string Lit(object? v) => v switch
        {
            null => "NULL",
            long or int => Convert.ToString(v, System.Globalization.CultureInfo.InvariantCulture)!,
            _ => $"N'{v.ToString()!.Replace("'", "''")}'",
        };
        static string Inserts(string table, string[] cols, IList<Rec> rows, bool mssql, bool identity = false)
        {
            if (rows.Count == 0) return "";
            var sb = new StringBuilder($"-- {table}: {rows.Count} rows\n");
            if (mssql && identity) sb.Append($"SET IDENTITY_INSERT dbo.{table} ON;\n");
            for (var i = 0; i < rows.Count; i += 50)
            {
                var chunk = rows.Skip(i).Take(50);
                sb.Append($"INSERT INTO {(mssql ? "dbo." : "")}{table} ({string.Join(", ", cols)}) VALUES\n");
                sb.Append(string.Join(",\n", chunk.Select(r => $"  ({string.Join(", ", cols.Select(c => Lit(r.GetValueOrDefault(c))))})"))).Append(";\n");
            }
            if (mssql && identity) sb.Append($"SET IDENTITY_INSERT dbo.{table} OFF;\n");
            return sb.Append('\n').ToString();
        }
        string Build(bool mssql)
        {
            var p = mssql ? "dbo." : "";
            var sql = new StringBuilder($"""
                /* =====================================================================
                   Campus Club & Event Management System - sample data ({(mssql ? "SQL Server" : "MySQL")})
                   Generated by app/Tools/SampleData.cs (dotnet run -- generate-sample-data) - do not edit by hand.
                   Run AFTER 01_create_database.sql.
                   All sample accounts use the test password  {SamplePassword}
                   ===================================================================== */
                {(mssql ? "USE CampusClubDB;\nGO\nSET NOCOUNT ON;\n" : "USE CampusClubDB;\n")}

                """);
            sql.Append(mssql ? "BEGIN TRANSACTION;\n" : "START TRANSACTION;\n");
            var userRows = users.Select(u => { var r = new Rec(); foreach (var kv in u) r[kv.Key] = kv.Value; r["PasswordHash"] = hash; r["AccountStatus"] = "Active"; r["MustChangePassword"] = 0L; return r; }).ToList();
            sql.Append(Inserts("Users", ["UserID", "Username", "PasswordHash", "FirstName", "LastName", "Email", "Phone", "UserType", "AccountStatus", "MustChangePassword", "CreatedAt"], userRows, mssql, true));
            sql.Append(Inserts("Admin", ["UserID", "Position", "Office", "CreatedByAdminID"], admins, mssql));
            sql.Append(Inserts("FacultyAdvisor", ["UserID", "StaffNumber", "Title", "Department", "OfficeLocation"], advisors, mssql));
            sql.Append(Inserts("Student", ["UserID", "StudentNumber", "Major", "AcademicYear", "EnrollmentDate"], students, mssql));
            // clubs are inserted with their working status (Gaming club Active, suspended later)
            sql.Append(Inserts("Club", ["ClubID", "Name", "Category", "Description", "MeetingSchedule", "ContactEmail", "Status", "RequestDate", "FounderStudentID", "ApprovedByAdminID", "ApprovalDecisionDate", "AdvisorID", "AdvisorAssignedDate"], clubs, mssql, true));
            sql.Append(Inserts("Membership", ["StudentID", "ClubID", "Role", "Status", "ApplicationDate", "JoinDate"], memberships, mssql));
            var venueRows = venues.Select(v => new Rec { ["VenueID"] = v.Id, ["Name"] = v.Item2, ["VenueType"] = v.Item3, ["Building"] = v.Item4, ["RoomNumber"] = v.Item5, ["Capacity"] = v.Capacity, ["Status"] = "Active" }).ToList();
            sql.Append(Inserts("Venue", ["VenueID", "Name", "VenueType", "Building", "RoomNumber", "Capacity", "Status"], venueRows, mssql, true));
            sql.Append(Inserts("VenueFacility", ["VenueID", "Facility"], venues.SelectMany(v => v.Facilities.Select(f => new Rec { ["VenueID"] = v.Id, ["Facility"] = f })).ToList(), mssql));
            sql.Append(Inserts("Event", ["EventID", "ClubID", "CreatedByStudentID", "Title", "Description", "Category", "StartDateTime", "EndDateTime", "ExpectedAttendance", "Capacity", "Status", "CreatedAt", "ApprovedByAdvisorID", "ApprovalDecisionDate", "ApprovalComment"], ordered.Select(e => e.Row()).ToList(), mssql, true));
            sql.Append(Inserts("VenueBooking", ["BookingID", "EventID", "VenueID", "RequestedByStudentID", "StartTime", "EndTime", "Status", "RequestedAt", "HandledByAdminID", "HandledAt", "AdminNote"], bookings, mssql, true));
            sql.Append(Inserts("Registration", ["StudentID", "EventID", "RegisteredAt", "Status", "AttendanceStatus"], registrations, mssql));
            sql.Append("-- registrations cancelled by the students\n");
            foreach (var r in cancelledRegs) sql.Append($"UPDATE {p}Registration SET Status = 'Cancelled' WHERE StudentID = {r["StudentID"]} AND EventID = {r["EventID"]};\n");
            sql.Append('\n').Append(Inserts("Feedback", ["StudentID", "EventID", "Rating", "Comment", "SubmittedAt"], feedback, mssql));
            sql.Append("-- past events become Completed / Cancelled after attendance and feedback\n");
            var completed = ordered.Where(e => e.FinalStatus == "Completed").Select(e => e.EventID).ToList();
            var cancelled = ordered.Where(e => e.FinalStatus == "Cancelled").Select(e => e.EventID).ToList();
            if (completed.Count > 0) sql.Append($"UPDATE {p}Event SET Status = 'Completed' WHERE EventID IN ({string.Join(", ", completed)});\n");
            if (cancelled.Count > 0) sql.Append($"UPDATE {p}Event SET Status = 'Cancelled' WHERE EventID IN ({string.Join(", ", cancelled)});\n");
            sql.Append('\n').Append(Inserts("Budget", ["ClubID", "FiscalYear", "AllocatedAmount", "AllocatedByAdminID", "AllocationDate", "LastAdjustedAt", "Notes"], budgets, mssql));
            sql.Append(Inserts("ExpenseRequest", ["ExpenseID", "EventID", "ClubID", "FiscalYear", "SubmittedByStudentID", "Amount", "Category", "Description", "SubmittedAt", "Status", "ReviewedByAdvisorID", "DecisionDate", "Justification"], expenses, mssql, true));
            sql.Append(Inserts("Announcement", ["AnnouncementID", "AuthorUserID", "ClubID", "EventID", "Title", "Body", "Audience", "PublishedAt"], announcements, mssql, true));
            sql.Append(Inserts("AnnouncementRead", ["StudentID", "AnnouncementID", "ReadAt"], reads, mssql));
            sql.Append(Inserts("AdvisorNote", ["NoteID", "AdvisorID", "ClubID", "NoteType", "Content", "CreatedAt"], notes, mssql, true));
            sql.Append("-- final states: the Gaming club is suspended, the old seminar room is retired\n");
            sql.Append($"UPDATE {p}Club SET Status = 'Suspended' WHERE ClubID = 13;\n");
            sql.Append($"UPDATE {p}Venue SET Status = 'Retired' WHERE VenueID = 12;\n");
            sql.Append(mssql ? "COMMIT TRANSACTION;\nGO\n" : "COMMIT;\n");
            if (!mssql) // make sure AUTO_INCREMENT continues after the explicit IDs
                sql.Append($"\nALTER TABLE Users AUTO_INCREMENT = {nextUser};\nALTER TABLE Club AUTO_INCREMENT = {clubs.Count + 1};\nALTER TABLE Venue AUTO_INCREMENT = {venues.Count + 1};\nALTER TABLE Event AUTO_INCREMENT = {nextEvent};\nALTER TABLE VenueBooking AUTO_INCREMENT = {nextBooking};\nALTER TABLE ExpenseRequest AUTO_INCREMENT = {nextExpense};\nALTER TABLE Announcement AUTO_INCREMENT = {nextAnn};\nALTER TABLE AdvisorNote AUTO_INCREMENT = {nextNote};\n");
            return sql.ToString();
        }

        var root = outRoot ?? Path.Combine(EnvFile.RepositoryRoot() ?? Directory.GetCurrentDirectory(), "database");
        Directory.CreateDirectory(Path.Combine(root, "mysql"));
        Directory.CreateDirectory(Path.Combine(root, "sqlserver"));
        var utf8 = new UTF8Encoding(false);
        File.WriteAllText(Path.Combine(root, "mysql", "02_sample_data.sql"), Build(false), utf8);
        File.WriteAllText(Path.Combine(root, "sqlserver", "02_sample_data.sql"), Build(true), utf8);

        Console.WriteLine($"Users {users.Count + 1}, Student {students.Count}, Admin {admins.Count + 1}, FacultyAdvisor {advisors.Count}, Club {clubs.Count}, " +
            $"Membership {memberships.Count}, Venue {venues.Count}, Event {ordered.Count}, VenueBooking {bookings.Count}, Registration {registrations.Count}, " +
            $"Feedback {feedback.Count}, Budget {budgets.Count}, ExpenseRequest {expenses.Count}, Announcement {announcements.Count}, " +
            $"AnnouncementRead {reads.Count}, AdvisorNote {notes.Count}");
        Console.WriteLine($"Written to {root}");
    }
}
