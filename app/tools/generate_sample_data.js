/*
 * Generates the sample data for CampusClubDB in two dialects:
 *   ../database/mysql/02_sample_data.sql
 *   ../database/sqlserver/02_sample_data.sql
 *
 * The data is deterministic (seeded random generator) and respects every
 * business rule enforced by the triggers: approved events before registration,
 * attendance before feedback, no overlapping confirmed venue bookings,
 * budget ceilings, leaders submit expenses, advisors decide for their clubs.
 *
 * "Today" in the data set is 2026-12-09. Fiscal year = academic year start
 * (September 2026 - August 2027 is FiscalYear 2026).
 *
 * Every sample account uses the test password  Club@2026
 * (the bootstrap admin is created by 01_create_database.sql).
 */
const fs = require('fs');
const path = require('path');
const bcrypt = require('bcryptjs');

const SAMPLE_PASSWORD = 'Club@2026';
const TODAY = new Date('2026-12-09T09:00:00');

// ---------- deterministic random ----------
let seed = 20261209;
function rnd() {
  seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
}
const ri = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const pick = (arr) => arr[Math.floor(rnd() * arr.length)];
function shuffle(arr) { const a = arr.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }

// ---------- helpers ----------
const pad = (n) => String(n).padStart(2, '0');
const dt = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:00`;
const dOnly = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const addMin = (d, m) => new Date(d.getTime() + m * 60000);
const addDays = (d, n) => new Date(d.getTime() + n * 86400000);
const fiscalYear = (d) => (d.getMonth() >= 8 ? d.getFullYear() : d.getFullYear() - 1);

const hash = bcrypt.hashSync(SAMPLE_PASSWORD, 10);

// ---------- people ----------
const users = [];      // {UserID, Username, FirstName, LastName, Email, Phone, UserType, CreatedAt}
const students = [];   // {UserID, StudentNumber, Major, AcademicYear, EnrollmentDate}
const admins = [];     // {UserID, Position, Office, CreatedByAdminID}
const advisors = [];   // {UserID, StaffNumber, Title, Department, OfficeLocation}
let nextUser = 2;      // UserID 1 = bootstrap admin (created by the create script)

function addUser(first, last, type, username, created) {
  const u = {
    UserID: nextUser++, Username: username, FirstName: first, LastName: last,
    Email: `${username}@example.edu`, Phone: `01${ri(0, 2)}${String(ri(10000000, 99999999))}`,
    UserType: type, CreatedAt: created,
  };
  users.push(u);
  return u;
}

[['Mona', 'Hassan', 'Student Activities Officer', 'Student Affairs, Room 104'],
 ['Karim', 'Fathy', 'Venue & Events Coordinator', 'Student Affairs, Room 108']].forEach(([f, l, pos, off]) => {
  const u = addUser(f, l, 'Admin', `${f}.${l}`.toLowerCase(), '2026-08-20 10:00:00');
  admins.push({ UserID: u.UserID, Position: pos, Office: off, CreatedByAdminID: 1 });
});

const advisorSeed = [
  ['Ahmed', 'Samir', 'Associate Professor', 'Computer Science & AI'],
  ['Nour', 'Mahmoud', 'Professor', 'Physics'],
  ['Heba', 'Mostafa', 'Assistant Professor', 'Biomedical Sciences'],
  ['Tarek', 'Youssef', 'Associate Professor', 'Engineering'],
  ['Salma', 'Ibrahim', 'Assistant Professor', 'Humanities'],
  ['Omar', 'Khaled', 'Lecturer', 'Business'],
];
advisorSeed.forEach(([f, l, title, dept], i) => {
  const u = addUser(f, l, 'Advisor', `dr.${f}.${l}`.toLowerCase(), '2026-08-25 11:00:00');
  advisors.push({ UserID: u.UserID, StaffNumber: `FAC-${1001 + i}`, Title: title, Department: dept,
    OfficeLocation: `Academic Building ${pick(['A', 'B', 'C'])}, Office ${ri(201, 340)}` });
});

const firstNames = ['Youssef', 'Mariam', 'Omar', 'Salma', 'Ahmed', 'Nour', 'Mohamed', 'Farida', 'Ali', 'Habiba',
  'Hassan', 'Laila', 'Mostafa', 'Jana', 'Khaled', 'Malak', 'Ziad', 'Rana', 'Adham', 'Yara',
  'Seif', 'Hana', 'Amr', 'Dina', 'Karim', 'Reem', 'Tamer', 'Lina', 'Marwan', 'Aya',
  'Hazem', 'Nada', 'Ibrahim', 'Sara', 'Mahmoud', 'Noha', 'Abdelrahman', 'Menna', 'Fady', 'Rawan'];
const lastNames = ['Adel', 'Fawzy', 'Nabil', 'Saeed', 'Hamdy', 'Gaber', 'Ragab', 'Sherif', 'Kamal', 'Lotfy',
  'Mansour', 'Zaki', 'Shawky', 'Fouad', 'Helmy', 'Taha', 'Wahba', 'Attia', 'Barakat', 'Soliman'];
const majors = ['Computer Science & AI', 'Biomedical Sciences', 'Nanotechnology', 'Physics of Universe',
  'Renewable Energy Engineering', 'Aerospace Engineering', 'Communications & Information Eng.', 'Business Analytics'];
firstNames.forEach((f, i) => {
  const l = lastNames[i % lastNames.length];
  const year = ri(1, 4);
  const enrollYear = 2026 - year + 1;
  const u = addUser(f, l, 'Student', `${f}.${l}`.toLowerCase(), `2026-09-${pad(ri(1, 14))} ${pad(ri(9, 20))}:${pad(ri(0, 59))}:00`);
  students.push({ UserID: u.UserID, StudentNumber: `${enrollYear}0${String(1000 + i * 37).padStart(4, '0')}`,
    Major: pick(majors), AcademicYear: year, EnrollmentDate: `${enrollYear}-09-01` });
});
const S = students.map((s) => s.UserID);
const adv = advisors.map((a) => a.UserID);

// ---------- clubs ----------
const clubSeed = [
  ['Robotics & AI Club', 'Technical', 'Builds robots and AI projects; weekly build nights and an annual robotics competition.', 'Mondays 17:00, Lab 2'],
  ['Competitive Programming Club', 'Technical', 'Training for ICPC-style contests with weekly problem-solving sessions.', 'Wednesdays 16:00'],
  ['Debate Society', 'Academic', 'British Parliamentary debate practice and inter-university tournaments.', 'Tuesdays 18:00'],
  ['Astronomy Club', 'Academic', 'Stargazing nights, telescope sessions and talks on astrophysics.', 'Thursdays 19:00'],
  ['Photography Club', 'Arts', 'Photo walks, editing workshops and an end-of-term exhibition.', 'Sundays 15:00'],
  ['Music Ensemble', 'Arts', 'Student musicians rehearsing for campus concerts.', 'Saturdays 14:00'],
  ['Football Club', 'Sports', 'Five-a-side training and the inter-school football league.', 'Mondays & Thursdays 18:00'],
  ['Chess Club', 'Social', 'Casual games, rapid tournaments and chess strategy lessons.', 'Wednesdays 18:00'],
  ['Volunteering Circle', 'Volunteering', 'Community service projects and charity drives in 6th of October City.', 'Fridays 10:00'],
  ['Entrepreneurship Club', 'Other', 'Startup talks, pitch nights and founder mentoring.', 'Tuesdays 17:00'],
  ['Model United Nations', 'Cultural', 'MUN training, resolution writing and the campus MUN conference.', 'Sundays 17:00'],
  ['Biotech Research Club', 'Academic', 'Journal club and hands-on lab skills for biotech students.', 'Thursdays 16:00'],
  ['Gaming Club', 'Social', 'Esports teams and game-night socials.', 'Fridays 18:00'],
  ['Film Society', 'Arts', 'Weekly screenings and discussions of classic and modern films.', 'Thursdays 20:00'],
  ['Hiking & Outdoors Club', 'Sports', 'Weekend hikes and desert camping trips.', 'Saturdays 08:00'],
  ['Crypto Trading Club', 'Other', 'Discussion group on cryptocurrency trading strategies.', null],
];
const clubs = [];
clubSeed.forEach(([name, cat, desc, sched], i) => {
  const id = i + 1;
  let status = 'Active';
  if (id === 14 || id === 15) status = 'Pending';
  if (id === 16) status = 'Rejected';
  const decided = status === 'Active' || status === 'Rejected';
  clubs.push({
    ClubID: id, Name: name, Category: cat, Description: desc, MeetingSchedule: sched,
    ContactEmail: name.toLowerCase().replace(/[^a-z]+/g, '.').replace(/^\.|\.$/g, '') + '@example.edu',
    Status: status, FinalStatus: id === 13 ? 'Suspended' : status,
    RequestDate: id <= 13 ? `2026-09-${pad(1 + (i % 10))}` : `2026-11-${pad(20 + i - 13)}`,
    FounderStudentID: S[(i * 3) % S.length],
    ApprovedByAdminID: decided ? (id % 2 ? 1 : 2) : null,
    ApprovalDecisionDate: decided ? (id <= 13 ? `2026-09-${pad(12 + (i % 10))}` : '2026-12-01') : null,
    AdvisorID: id <= 13 ? adv[i % adv.length] : null,
    AdvisorAssignedDate: id <= 13 ? `2026-09-${pad(14 + (i % 10))}` : null,
  });
});
const activeClubs = clubs.filter((c) => c.ClubID <= 13); // 13 = Gaming, suspended at the end
const clubById = Object.fromEntries(clubs.map((c) => [c.ClubID, c]));

// ---------- memberships ----------
const memberships = [];
const leaders = {}; // ClubID -> [president, treasurer, ...]
const presidents = shuffle(S).slice(0, activeClubs.length);
activeClubs.forEach((c, i) => {
  const pres = presidents[i];
  const pool = shuffle(S.filter((s) => s !== pres));
  const count = ri(9, 14);
  const chosen = [pres, ...pool.slice(0, count)];
  const roles = ['President', 'VicePresident', 'Treasurer', 'Secretary'];
  leaders[c.ClubID] = [];
  chosen.forEach((sid, k) => {
    const app = addDays(new Date(`${c.ApprovalDecisionDate}T10:00:00`), ri(0, 20));
    let status = 'Active'; let role = 'Member'; let join = dOnly(addDays(app, ri(1, 5)));
    if (k < 3) { role = roles[k === 0 ? 0 : (k === 1 ? 2 : 3)]; leaders[c.ClubID].push(sid); }
    else if (k >= chosen.length - 2) { status = pick(['Pending', 'Pending', 'Withdrawn', 'Rejected']); join = status === 'Withdrawn' ? join : null; }
    memberships.push({ StudentID: sid, ClubID: c.ClubID, Role: role, Status: status, ApplicationDate: dOnly(app), JoinDate: join });
  });
});
// the founders of the pending clubs are not leaders yet
const isActiveMember = (sid, cid) => memberships.some((m) => m.StudentID === sid && m.ClubID === cid && m.Status === 'Active');

// ---------- venues ----------
const venueSeed = [
  ['Main Auditorium', 'Auditorium', 'Academic Building A', null, 400, ['Projector', 'Sound System', 'Stage Lighting', 'Air Conditioning', 'Wheelchair Access']],
  ['Multipurpose Hall', 'Hall', 'Student Center', null, 200, ['Sound System', 'Projector', 'Air Conditioning']],
  ['Lecture Hall A', 'Hall', 'Academic Building B', 'B-001', 150, ['Projector', 'Whiteboard', 'Air Conditioning']],
  ['Lecture Hall B', 'Hall', 'Academic Building B', 'B-002', 120, ['Projector', 'Whiteboard']],
  ['Open Air Theater', 'Outdoor', 'Central Plaza', null, 250, ['Sound System', 'Stage Lighting']],
  ['Sports Field', 'Outdoor', 'Sports Complex', null, 300, ['Floodlights']],
  ['Computer Lab 2', 'Lab', 'Academic Building C', 'C-210', 30, ['Computers', 'Projector', 'Wi-Fi']],
  ['Physics Lab', 'Lab', 'Science Building', 'S-120', 25, ['Lab Benches', 'Projector']],
  ['Classroom S-101', 'Classroom', 'Science Building', 'S-101', 40, ['Whiteboard', 'Projector']],
  ['Classroom S-205', 'Classroom', 'Science Building', 'S-205', 35, ['Whiteboard']],
  ['Conference Room 1', 'Classroom', 'Student Center', 'SC-12', 20, ['Screen', 'Wi-Fi', 'Air Conditioning']],
  ['Old Seminar Room', 'Classroom', 'Academic Building A', 'A-015', 30, ['Whiteboard']],
];
const venues = venueSeed.map(([n, t, b, r, cap, fac], i) => ({ VenueID: i + 1, Name: n, VenueType: t, Building: b, RoomNumber: r, Capacity: cap, Status: i === 11 ? 'Retired' : 'Active', Facilities: fac }));

// ---------- events ----------
const eventIdeas = {
  1: [['Intro to ROS Workshop', 'Workshop', 30], ['Line-Follower Robot Competition', 'Competition', 120], ['Computer Vision in Robotics', 'Talk', 100], ['Robot Build Night', 'Meeting', 25]],
  2: [['Weekly Contest Training #5', 'Workshop', 30], ['Campus Programming Contest', 'Competition', 100], ['Dynamic Programming Masterclass', 'Talk', 40]],
  3: [['Novice Debate Workshop', 'Workshop', 40], ['Inter-University Debate Open', 'Competition', 150], ['Public Speaking Clinic', 'Workshop', 35]],
  4: [['Stargazing Night: Geminids', 'Social', 200], ['Black Holes Explained', 'Talk', 120], ['Telescope Basics', 'Workshop', 25]],
  5: [['Campus Photo Walk', 'Trip', 35], ['Lightroom Editing Workshop', 'Workshop', 30], ['Term Photo Exhibition', 'Social', 150]],
  6: [['Autumn Acoustic Night', 'Social', 200], ['Winter Concert', 'Social', 380], ['Open Rehearsal', 'Meeting', 35]],
  7: [['Five-a-Side Tournament', 'Competition', 120], ['Fitness & Conditioning Session', 'Workshop', 40], ['Inter-School League Final', 'Competition', 250]],
  8: [['Rapid Chess Tournament', 'Competition', 40], ['Openings Strategy Lesson', 'Workshop', 20], ['Simultaneous Exhibition', 'Social', 35]],
  9: [['Winter Clothes Drive', 'Social', 120], ['Orphanage Visit', 'Trip', 25], ['Blood Donation Day', 'Social', 150]],
  10: [['Startup Pitch Night', 'Competition', 120], ['From Idea to MVP', 'Talk', 100], ['Founder Fireside Chat', 'Talk', 150]],
  11: [['MUN Delegate Training', 'Workshop', 40], ['Campus MUN Conference', 'Competition', 200]],
  12: [['CRISPR Journal Club', 'Meeting', 20], ['Lab Skills: PCR Basics', 'Workshop', 25], ['Biotech Careers Panel', 'Talk', 120]],
  13: [['Esports Qualifier', 'Competition', 30], ['Retro Game Night', 'Social', 35]],
};
// date plan: past events Sep 20 - Dec 6, upcoming Dec 12 - Jan 25
const events = [];
let nextEvent = 1;
const slotStarts = [];
for (let d = new Date('2026-09-20T00:00:00'); d < new Date('2027-01-26T00:00:00'); d = addDays(d, 1)) slotStarts.push(new Date(d));
Object.entries(eventIdeas).forEach(([cid, list]) => {
  list.forEach(([title, cat, cap], k) => {
    events.push({ ClubID: Number(cid), Title: title, Category: cat, Capacity: cap, k, n: list.length });
  });
});
// assign dates and statuses
const ordered = shuffle(events);
ordered.forEach((e, idx) => {
  const frac = idx / ordered.length;
  const day = slotStarts[Math.min(slotStarts.length - 1, Math.floor(frac * slotStarts.length) + ri(0, 2))];
  const startHour = pick([10, 12, 14, 16, 17, 18]);
  e.StartDateTime = new Date(day.getFullYear(), day.getMonth(), day.getDate(), startHour, pick([0, 30]));
  e.EndDateTime = addMin(e.StartDateTime, pick([90, 120, 120, 180]));
});
ordered.sort((a, b) => a.StartDateTime - b.StartDateTime);
ordered.forEach((e) => { e.EventID = nextEvent++; });
const pastEvents = ordered.filter((e) => e.EndDateTime < TODAY);
const futureEvents = ordered.filter((e) => e.StartDateTime > TODAY);
pastEvents.forEach((e, i) => {
  e.FinalStatus = 'Completed';
  if (i % 11 === 5) e.FinalStatus = 'Cancelled';
  if (i % 13 === 7) e.FinalStatus = 'Rejected';
});
futureEvents.forEach((e, i) => {
  e.FinalStatus = (i % 3 === 2) ? 'Proposed' : 'Approved';
  if (i === futureEvents.length - 1) e.FinalStatus = 'Rejected';
});
// the Gaming club (13) is suspended: none of its events are after the suspension
ordered.forEach((e) => {
  if (e.ClubID === 13 && e.StartDateTime > TODAY) { e.FinalStatus = 'Rejected'; }
});
ordered.forEach((e) => {
  const c = clubById[e.ClubID];
  e.CreatedByStudentID = leaders[e.ClubID][0];
  e.CreatedAt = dt(addDays(e.StartDateTime, -ri(14, 30)));
  e.Description = `${e.Title} organized by the ${c.Name}. Open to all students; registration is required.`;
  e.ExpectedAttendance = Math.round(e.Capacity * (0.6 + rnd() * 0.3));
  // insert status: events that will be Completed/Cancelled must be Approved first
  e.InsertStatus = ['Completed', 'Cancelled'].includes(e.FinalStatus) ? 'Approved' : e.FinalStatus;
  if (e.FinalStatus !== 'Proposed') {
    e.ApprovedByAdvisorID = c.AdvisorID;
    e.ApprovalDecisionDate = dt(addDays(new Date(e.CreatedAt.replace(' ', 'T')), ri(1, 4)));
    e.ApprovalComment = e.FinalStatus === 'Rejected'
      ? pick(['Clashes with the midterm exam week.', 'Budget plan is missing; please resubmit with details.', 'Please merge with the similar event already approved.'])
      : pick(['Approved.', 'Approved - please share the agenda with members.', 'Approved, good initiative.', 'Approved; keep attendance records.']);
  }
});
// one small, already-full upcoming event to demonstrate the capacity rule
const fullEvent = futureEvents.find((e) => e.FinalStatus === 'Approved' && e.Capacity <= 30);
if (fullEvent) { fullEvent.Capacity = 12; fullEvent.ExpectedAttendance = 12; }

// ---------- venue bookings ----------
const bookings = [];
let nextBooking = 1;
const confirmedByVenue = {};
function venueFree(vid, s, e) { return !(confirmedByVenue[vid] || []).some(([a, b]) => s < b && a < e); }
ordered.forEach((e) => {
  if (e.FinalStatus === 'Rejected') return;
  const s = addMin(e.StartDateTime, -30); const en = addMin(e.EndDateTime, 30);
  const candidates = venues.filter((v) => v.Status === 'Active' && v.Capacity >= e.Capacity).sort((a, b) => a.Capacity - b.Capacity);
  const v = candidates.find((x) => venueFree(x.VenueID, s, en)) || candidates[0];
  const requestedAt = dt(addDays(e.StartDateTime, -ri(7, 12)));
  let status = 'Confirmed';
  if (e.FinalStatus === 'Proposed') status = 'Requested';
  if (e.FinalStatus === 'Cancelled') status = 'Cancelled';
  // a few rejected requests first (e.g. the requested room was too big / taken)
  if (e.EventID % 9 === 4 && status === 'Confirmed') {
    const alt = candidates[candidates.length - 1];
    bookings.push({ BookingID: nextBooking++, EventID: e.EventID, VenueID: alt.VenueID, RequestedByStudentID: e.CreatedByStudentID,
      StartTime: dt(s), EndTime: dt(en), Status: 'Rejected', RequestedAt: requestedAt, HandledByAdminID: 3,
      HandledAt: dt(addDays(new Date(requestedAt.replace(' ', 'T')), 1)), AdminNote: 'Venue is larger than needed; please request a smaller room.' });
  }
  const handled = status === 'Confirmed' || status === 'Cancelled';
  bookings.push({ BookingID: nextBooking++, EventID: e.EventID, VenueID: v.VenueID, RequestedByStudentID: e.CreatedByStudentID,
    StartTime: dt(s), EndTime: dt(en), Status: status, RequestedAt: requestedAt,
    HandledByAdminID: handled ? pick([2, 3]) : null,
    HandledAt: handled ? dt(addDays(new Date(requestedAt.replace(' ', 'T')), ri(1, 2))) : null,
    AdminNote: handled ? (status === 'Cancelled' ? 'Event cancelled by the club.' : 'Confirmed.') : null });
  if (status === 'Confirmed') (confirmedByVenue[v.VenueID] = confirmedByVenue[v.VenueID] || []).push([s, en]);
});

// ---------- registrations, attendance, feedback ----------
const registrations = [];
const feedback = [];
const comments = ['Very well organized.', 'Learned a lot, thanks!', 'Great speakers.', 'The room was too crowded.',
  'Would love a follow-up session.', 'Started late but content was good.', 'Excellent event.', 'Fun and useful.',
  'Needed more hands-on time.', 'Good atmosphere.', null, null];
ordered.forEach((e) => {
  if (!['Completed', 'Cancelled', 'Approved'].includes(e.FinalStatus)) return;
  const max = Math.min(e.Capacity, S.length);
  let n = e === fullEvent ? e.Capacity : Math.round(max * (0.35 + rnd() * 0.5));
  if (e.FinalStatus === 'Approved' && e !== fullEvent) n = Math.round(n * 0.6);
  const members = shuffle(memberships.filter((m) => m.ClubID === e.ClubID && m.Status === 'Active').map((m) => m.StudentID));
  const others = shuffle(S.filter((s) => !members.includes(s)));
  const regs = [...members, ...others].slice(0, n);
  regs.forEach((sid) => {
    const r = { StudentID: sid, EventID: e.EventID, RegisteredAt: dt(addDays(e.StartDateTime, -ri(1, 10))), Status: 'Registered', AttendanceStatus: 'Pending' };
    if (e.FinalStatus === 'Completed') {
      if (rnd() < 0.08) r.FinalStatus = 'Cancelled';
      else r.AttendanceStatus = rnd() < 0.78 ? 'Attended' : 'Absent';
    }
    if (e.FinalStatus === 'Approved' && e !== fullEvent && rnd() < 0.1) r.FinalStatus = 'Cancelled';
    registrations.push(r);
    if (r.AttendanceStatus === 'Attended' && rnd() < 0.6) {
      const base = ri(3, 5);
      feedback.push({ StudentID: sid, EventID: e.EventID, Rating: rnd() < 0.12 ? ri(1, 2) : base,
        Comment: pick(comments), SubmittedAt: dt(addDays(e.EndDateTime, ri(0, 3))) });
    }
  });
});

// ---------- budgets & expenses ----------
const budgets = [];
const expenses = [];
let nextExpense = 1;
activeClubs.forEach((c) => {
  budgets.push({ ClubID: c.ClubID, FiscalYear: 2026, AllocatedAmount: ri(8, 30) * 1000, AllocatedByAdminID: pick([1, 2]),
    AllocationDate: '2026-09-25', LastAdjustedAt: null, Notes: 'Annual allocation for 2026/2027.' });
  if (c.ClubID <= 6) budgets.push({ ClubID: c.ClubID, FiscalYear: 2025, AllocatedAmount: ri(6, 20) * 1000, AllocatedByAdminID: 1,
    AllocationDate: '2025-09-28', LastAdjustedAt: null, Notes: 'Annual allocation for 2025/2026.' });
});
budgets.find((b) => b.ClubID === 1 && b.FiscalYear === 2026).LastAdjustedAt = '2026-11-15 12:00:00';
const expenseCats = { Workshop: ['Printing', 'Equipment', 'Catering'], Talk: ['Catering', 'Marketing', 'Printing'],
  Competition: ['Prizes', 'Catering', 'Printing'], Social: ['Catering', 'Marketing', 'Equipment'], Trip: ['Transport', 'Catering'],
  Meeting: ['Catering', 'Printing'], Other: ['Other'] };
const spent = {};
ordered.forEach((e) => {
  if (!['Completed', 'Approved'].includes(e.FinalStatus)) return;
  const b = budgets.find((x) => x.ClubID === e.ClubID && x.FiscalYear === fiscalYear(e.StartDateTime));
  if (!b) return;
  const cats = expenseCats[e.Category];
  const count = e.Capacity >= 100 ? 2 : 1;
  for (let k = 0; k < count; k++) {
    const cat = cats[k % cats.length];
    const amount = ri(4, 40) * 50;
    const submitter = leaders[e.ClubID][k % leaders[e.ClubID].length];
    const submitted = addDays(e.StartDateTime, -ri(5, 12));
    let status = e.FinalStatus === 'Completed' ? (rnd() < 0.85 ? 'Approved' : 'Rejected') : pick(['Pending', 'Pending', 'Approved']);
    const key = `${b.ClubID}-${b.FiscalYear}`;
    if (status === 'Approved' && (spent[key] || 0) + amount > b.AllocatedAmount) status = 'Rejected';
    if (status === 'Approved') spent[key] = (spent[key] || 0) + amount;
    const decided = status !== 'Pending';
    expenses.push({ ExpenseID: nextExpense++, EventID: e.EventID, ClubID: e.ClubID, FiscalYear: b.FiscalYear,
      SubmittedByStudentID: submitter, Amount: amount, Category: cat,
      Description: `${cat} for "${e.Title}"`, SubmittedAt: dt(submitted), Status: status,
      ReviewedByAdvisorID: decided ? clubById[e.ClubID].AdvisorID : null,
      DecisionDate: decided ? dt(addDays(submitted, ri(1, 3))) : null,
      Justification: decided ? (status === 'Approved' ? pick(['Reasonable cost.', 'Approved within budget.', 'Quotation attached; approved.'])
        : pick(['Amount too high for the expected attendance.', 'Please get a second quotation.', 'Not an eligible expense category.'])) : null });
  }
});

// ---------- announcements & reads ----------
const announcements = [];
const reads = [];
let nextAnn = 1;
function addAnn(author, audience, clubId, eventId, title, body, when) {
  const a = { AnnouncementID: nextAnn++, AuthorUserID: author, ClubID: clubId, EventID: eventId, Title: title, Body: body, Audience: audience, PublishedAt: when };
  announcements.push(a); return a;
}
addAnn(1, 'Everyone', null, null, 'Welcome to the new club management system', 'All club activities for 2026/2027 are now managed through this system: memberships, events, venue bookings and budgets.', '2026-09-10 09:00:00');
addAnn(2, 'AllStudents', null, null, 'Club fair on September 22', 'Meet all active clubs at the Central Plaza on Tuesday, September 22, from 12:00 to 16:00.', '2026-09-15 10:30:00');
addAnn(2, 'AllClubLeaders', null, null, 'Budget requests deadline', 'Club leaders: submit all expense requests for autumn events at least 5 days before the event date.', '2026-09-26 11:00:00');
addAnn(3, 'AllClubLeaders', null, null, 'Venue booking rules', 'Venue requests must cover the full event time including set-up. The Old Seminar Room is retired and can no longer be booked.', '2026-10-02 09:30:00');
addAnn(1, 'AllStudents', null, null, 'Final exams: no events in the exam weeks', 'No club events will be approved during the final exam period (January 3 - January 15).', '2026-11-20 13:00:00');
addAnn(2, 'Everyone', null, null, 'Activity points now visible', 'Students can now see their activity points from event attendance, feedback and board roles on the My activity page.', '2026-11-28 15:00:00');
activeClubs.forEach((c, i) => {
  const pres = leaders[c.ClubID][0];
  addAnn(pres, 'ClubMembers', c.ClubID, null, `${c.Name}: first meeting`, `Welcome to the ${c.Name}! Our first general meeting is next week (${c.MeetingSchedule}).`, `2026-09-${pad(20 + (i % 9))} 18:00:00`);
  if (i % 2 === 0) addAnn(pres, 'ClubMembers', c.ClubID, null, `${c.Name}: board elections results`, 'Thank you for voting. The new board for this year is now listed on the club page.', `2026-10-${pad(5 + i)} 19:00:00`);
});
ordered.filter((e) => e.FinalStatus === 'Cancelled').forEach((e) => {
  addAnn(e.CreatedByStudentID, 'EventRegistrants', null, e.EventID, `Cancelled: ${e.Title}`, `Unfortunately "${e.Title}" has been cancelled. We apologise for the inconvenience.`, dt(addDays(e.StartDateTime, -2)));
});
ordered.filter((e) => e.FinalStatus === 'Approved').slice(0, 3).forEach((e) => {
  addAnn(e.CreatedByStudentID, 'EventRegistrants', null, e.EventID, `Reminder: ${e.Title}`, `A reminder that "${e.Title}" takes place on ${dOnly(e.StartDateTime)}. Please arrive 10 minutes early.`, dt(addDays(TODAY, -1)));
});
const readSet = new Set();
announcements.forEach((a) => {
  let audience = [];
  if (['Everyone', 'AllStudents'].includes(a.Audience)) audience = S;
  else if (a.Audience === 'AllClubLeaders') audience = [...new Set(Object.values(leaders).flat())];
  else if (a.Audience === 'ClubMembers') audience = memberships.filter((m) => m.ClubID === a.ClubID && m.Status === 'Active').map((m) => m.StudentID);
  else audience = registrations.filter((r) => r.EventID === a.EventID).map((r) => r.StudentID);
  audience.forEach((sid) => {
    if (rnd() < 0.45 && !readSet.has(`${sid}-${a.AnnouncementID}`)) {
      readSet.add(`${sid}-${a.AnnouncementID}`);
      reads.push({ StudentID: sid, AnnouncementID: a.AnnouncementID, ReadAt: dt(addMin(new Date(a.PublishedAt.replace(' ', 'T')), ri(30, 4000))) });
    }
  });
});

// ---------- advisor notes ----------
const notes = [];
let nextNote = 1;
const noteTexts = {
  Note: ['Please send me the agenda one week before each event.', 'Remember to record attendance right after every event.', 'Good progress on the membership drive this month.'],
  Remark: ['Attendance at the last two events was below 60% of registrations; consider reminders.', 'Feedback ratings are excellent, keep it up.', 'Budget usage is on track for the term.'],
  Warning: ['Two expense requests were submitted after the event date. This must not happen again.', 'The club held an unapproved gathering in a booked room. Next time the club may be suspended.'],
};
activeClubs.forEach((c, i) => {
  const k = i % 3 === 0 ? 2 : 1;
  for (let j = 0; j < k; j++) {
    const type = j === 0 ? pick(['Note', 'Remark']) : 'Remark';
    notes.push({ NoteID: nextNote++, AdvisorID: c.AdvisorID, ClubID: c.ClubID, NoteType: type, Content: pick(noteTexts[type]), CreatedAt: `2026-${pad(10 + (j % 2))}-${pad(5 + i)} 12:00:00` });
  }
});
[13, 7].forEach((cid, i) => notes.push({ NoteID: nextNote++, AdvisorID: clubById[cid].AdvisorID, ClubID: cid, NoteType: 'Warning', Content: noteTexts.Warning[i], CreatedAt: `2026-11-${pad(10 + i * 5)} 10:00:00` }));

// =====================================================================
// SQL output
// =====================================================================
function lit(v, dialect) {
  if (v === null || v === undefined) return 'NULL';
  if (typeof v === 'number') return String(v);
  if (typeof v === 'boolean') return v ? '1' : '0';
  return `N'${String(v).replace(/'/g, "''")}'`;
}
function inserts(table, cols, rows, dialect, identity) {
  if (!rows.length) return '';
  let out = `-- ${table}: ${rows.length} rows\n`;
  if (dialect === 'mssql' && identity) out += `SET IDENTITY_INSERT dbo.${table} ON;\n`;
  for (let i = 0; i < rows.length; i += 50) {
    const chunk = rows.slice(i, i + 50);
    out += `INSERT INTO ${dialect === 'mssql' ? 'dbo.' : ''}${table} (${cols.join(', ')}) VALUES\n`;
    out += chunk.map((r) => `  (${cols.map((c) => lit(r[c], dialect)).join(', ')})`).join(',\n') + ';\n';
  }
  if (dialect === 'mssql' && identity) out += `SET IDENTITY_INSERT dbo.${table} OFF;\n`;
  return out + '\n';
}

function build(dialect) {
  const go = dialect === 'mssql' ? 'GO\n' : '';
  let sql = `/* =====================================================================
   Campus Club & Event Management System - sample data (${dialect === 'mssql' ? 'SQL Server' : 'MySQL'})
   Generated by app/tools/generate_sample_data.js - do not edit by hand.
   Run AFTER 01_create_database.sql.
   All sample accounts use the test password  ${SAMPLE_PASSWORD}
   ===================================================================== */
${dialect === 'mssql' ? 'USE CampusClubDB;\nGO\nSET NOCOUNT ON;\n' : 'USE CampusClubDB;\n'}
`;
  if (dialect === 'mssql') sql += 'BEGIN TRANSACTION;\n';
  else sql += 'START TRANSACTION;\n';
  const userRows = users.map((u) => ({ ...u, PasswordHash: hash, AccountStatus: 'Active', MustChangePassword: 0 }));
  sql += inserts('Users', ['UserID', 'Username', 'PasswordHash', 'FirstName', 'LastName', 'Email', 'Phone', 'UserType', 'AccountStatus', 'MustChangePassword', 'CreatedAt'], userRows, dialect, true);
  sql += inserts('Admin', ['UserID', 'Position', 'Office', 'CreatedByAdminID'], admins, dialect);
  sql += inserts('FacultyAdvisor', ['UserID', 'StaffNumber', 'Title', 'Department', 'OfficeLocation'], advisors, dialect);
  sql += inserts('Student', ['UserID', 'StudentNumber', 'Major', 'AcademicYear', 'EnrollmentDate'], students, dialect);
  // clubs are inserted with their working status (Gaming club Active, suspended later)
  sql += inserts('Club', ['ClubID', 'Name', 'Category', 'Description', 'MeetingSchedule', 'ContactEmail', 'Status', 'RequestDate', 'FounderStudentID', 'ApprovedByAdminID', 'ApprovalDecisionDate', 'AdvisorID', 'AdvisorAssignedDate'], clubs, dialect, true);
  sql += inserts('Membership', ['StudentID', 'ClubID', 'Role', 'Status', 'ApplicationDate', 'JoinDate'], memberships, dialect);
  sql += inserts('Venue', ['VenueID', 'Name', 'VenueType', 'Building', 'RoomNumber', 'Capacity', 'Status'], venues.map((v) => ({ ...v, Status: 'Active' })), dialect, true);
  sql += inserts('VenueFacility', ['VenueID', 'Facility'], venues.flatMap((v) => v.Facilities.map((f) => ({ VenueID: v.VenueID, Facility: f }))), dialect);
  const evRows = ordered.map((e) => ({ ...e, Status: e.InsertStatus, StartDateTime: dt(e.StartDateTime), EndDateTime: dt(e.EndDateTime),
    ApprovedByAdvisorID: e.ApprovedByAdvisorID ?? null, ApprovalDecisionDate: e.ApprovalDecisionDate ?? null, ApprovalComment: e.ApprovalComment ?? null }));
  sql += inserts('Event', ['EventID', 'ClubID', 'CreatedByStudentID', 'Title', 'Description', 'Category', 'StartDateTime', 'EndDateTime', 'ExpectedAttendance', 'Capacity', 'Status', 'CreatedAt', 'ApprovedByAdvisorID', 'ApprovalDecisionDate', 'ApprovalComment'], evRows, dialect, true);
  sql += inserts('VenueBooking', ['BookingID', 'EventID', 'VenueID', 'RequestedByStudentID', 'StartTime', 'EndTime', 'Status', 'RequestedAt', 'HandledByAdminID', 'HandledAt', 'AdminNote'], bookings, dialect, true);
  sql += inserts('Registration', ['StudentID', 'EventID', 'RegisteredAt', 'Status', 'AttendanceStatus'], registrations, dialect);
  sql += '-- registrations cancelled by the students\n';
  registrations.filter((r) => r.FinalStatus === 'Cancelled').forEach((r) => {
    sql += `UPDATE ${dialect === 'mssql' ? 'dbo.' : ''}Registration SET Status = 'Cancelled' WHERE StudentID = ${r.StudentID} AND EventID = ${r.EventID};\n`;
  });
  sql += '\n' + inserts('Feedback', ['StudentID', 'EventID', 'Rating', 'Comment', 'SubmittedAt'], feedback, dialect);
  sql += '-- past events become Completed / Cancelled after attendance and feedback\n';
  const p = dialect === 'mssql' ? 'dbo.' : '';
  const completed = ordered.filter((e) => e.FinalStatus === 'Completed').map((e) => e.EventID);
  const cancelled = ordered.filter((e) => e.FinalStatus === 'Cancelled').map((e) => e.EventID);
  if (completed.length) sql += `UPDATE ${p}Event SET Status = 'Completed' WHERE EventID IN (${completed.join(', ')});\n`;
  if (cancelled.length) sql += `UPDATE ${p}Event SET Status = 'Cancelled' WHERE EventID IN (${cancelled.join(', ')});\n`;
  sql += '\n' + inserts('Budget', ['ClubID', 'FiscalYear', 'AllocatedAmount', 'AllocatedByAdminID', 'AllocationDate', 'LastAdjustedAt', 'Notes'], budgets, dialect);
  sql += inserts('ExpenseRequest', ['ExpenseID', 'EventID', 'ClubID', 'FiscalYear', 'SubmittedByStudentID', 'Amount', 'Category', 'Description', 'SubmittedAt', 'Status', 'ReviewedByAdvisorID', 'DecisionDate', 'Justification'], expenses, dialect, true);
  sql += inserts('Announcement', ['AnnouncementID', 'AuthorUserID', 'ClubID', 'EventID', 'Title', 'Body', 'Audience', 'PublishedAt'], announcements, dialect, true);
  sql += inserts('AnnouncementRead', ['StudentID', 'AnnouncementID', 'ReadAt'], reads, dialect);
  sql += inserts('AdvisorNote', ['NoteID', 'AdvisorID', 'ClubID', 'NoteType', 'Content', 'CreatedAt'], notes, dialect, true);
  sql += `-- final states: the Gaming club is suspended, the old seminar room is retired\n`;
  sql += `UPDATE ${p}Club SET Status = 'Suspended' WHERE ClubID = 13;\n`;
  sql += `UPDATE ${p}Venue SET Status = 'Retired' WHERE VenueID = 12;\n`;
  sql += dialect === 'mssql' ? 'COMMIT TRANSACTION;\nGO\n' : 'COMMIT;\n';
  if (dialect === 'mysql') {
    // make sure AUTO_INCREMENT continues after the explicit IDs
    sql += `\nALTER TABLE Users AUTO_INCREMENT = ${nextUser};\nALTER TABLE Club AUTO_INCREMENT = ${clubs.length + 1};\nALTER TABLE Venue AUTO_INCREMENT = ${venues.length + 1};\nALTER TABLE Event AUTO_INCREMENT = ${nextEvent};\nALTER TABLE VenueBooking AUTO_INCREMENT = ${nextBooking};\nALTER TABLE ExpenseRequest AUTO_INCREMENT = ${nextExpense};\nALTER TABLE Announcement AUTO_INCREMENT = ${nextAnn};\nALTER TABLE AdvisorNote AUTO_INCREMENT = ${nextNote};\n`;
  }
  return sql;
}

const root = path.join(__dirname, '..', '..', 'database');
fs.mkdirSync(path.join(root, 'mysql'), { recursive: true });
fs.mkdirSync(path.join(root, 'sqlserver'), { recursive: true });
fs.writeFileSync(path.join(root, 'mysql', '02_sample_data.sql'), build('mysql'));
fs.writeFileSync(path.join(root, 'sqlserver', '02_sample_data.sql'), build('mssql'));

const summary = {
  Users: users.length + 1, Student: students.length, Admin: admins.length + 1, FacultyAdvisor: advisors.length,
  Club: clubs.length, Membership: memberships.length, Venue: venues.length, Event: ordered.length,
  VenueBooking: bookings.length, Registration: registrations.length, Feedback: feedback.length,
  Budget: budgets.length, ExpenseRequest: expenses.length, Announcement: announcements.length,
  AnnouncementRead: reads.length, AdvisorNote: notes.length,
};
console.log(JSON.stringify(summary, null, 1));
console.log('Demo accounts:', {
  admin: 'mona.hassan', advisor: users.find((u) => u.UserID === clubById[1].AdvisorID).Username,
  leader: users.find((u) => u.UserID === leaders[1][0]).Username,
  student: users.find((u) => u.UserType === 'Student' && !Object.values(leaders).flat().includes(u.UserID)).Username,
});
