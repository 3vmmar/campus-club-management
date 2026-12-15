/*
 * Builds the two implementation-phase reports as PDF:
 *   docs/CSAI202_F26_T0001_ProjectPhase1.pdf  - application screens, database, queries
 *   docs/CSAI202_F26_T0001_ProjectPhase2.pdf  - final report: analysis, design, implementation, workload
 *
 * The application is C# (app/); this report builder is a separate Node script.
 * Needs: Node 20+, Python 3 with pymupdf and Pillow, Microsoft Edge, and playwright-core
 *   (npm install playwright-core   or set PLAYWRIGHT_CORE to its folder).
 * Usage (from the project folder):  node docs/source/build_reports.js
 */
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

const DOCS = path.resolve(__dirname, '..');
const ROOT = path.resolve(DOCS, '..');
const SRC = __dirname;
const { chromium } = require(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const screens = require('./screens');
const workload = JSON.parse(fs.readFileSync(path.join(SRC, 'workload.json'), 'utf8'));
// name, area and title of every statement, read from the C# source app/Data/Queries.cs
const QUOTES = '"'.repeat(3);
const queries = [...fs.readFileSync(path.join(ROOT, 'app', 'Data', 'Queries.cs'), 'utf8')
  .matchAll(new RegExp(`new\\("([^"]+)", "([^"]+)", "((?:[^"\\\\]|\\\\.)*)", ${QUOTES}\\n([\\s\\S]*?)\\n\\s*${QUOTES}\\)`, 'g'))]
  .map((m) => ({ name: m[1], area: m[2], title: m[3], sql: m[4].trim() }));
const manifest = JSON.parse(fs.readFileSync(path.join(DOCS, 'screenshots', 'manifest.json'), 'utf8'));

// ---------------------------------------------------------------- helpers
const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const img = (file) => 'file:///' + path.join(SRC, 'img', file).replace(/\\/g, '/');
const table = (head, rows, cls = '') => `<table class="${cls}"><thead><tr>${head.map((h) => `<th>${h}</th>`).join('')}</tr></thead><tbody>${
  rows.map((r) => `<tr>${r.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('')}</tbody></table>`;
const ul = (items) => `<ul>${items.map((i) => `<li>${i}</li>`).join('')}</ul>`;

class Doc {
  constructor() { this.parts = []; this.n = 0; this.sub = 0; this.toc = []; this.part = null; }
  partTitle(letter, title, sub) { this.parts.push(`<section class="part"><div class="partletter">PART ${letter}</div><h1 class="parttitle">${title}</h1><p>${sub}</p></section>`); this.toc.push({ part: `Part ${letter} - ${title}` }); }
  h1(title) { this.n++; this.sub = 0; this.toc.push({ n: this.n, title }); this.parts.push(`<h1><span>${this.n}</span>${title}</h1>`); }
  h2(title) { this.sub++; this.parts.push(`<h2>${this.n}.${this.sub} ${title}</h2>`); }
  add(html) { this.parts.push(html); }
  tocHtml() {
    return `<h1 class="toc-title">Contents</h1><div class="toc">${this.toc.map((t) => (t.part
      ? `<div class="toc-part">${t.part}</div>` : `<div class="toc-row"><span>${t.n}</span>${t.title}</div>`)).join('')}</div>`;
  }
}

const cover = (title, date) => `<section class="cover">
  <div class="uni">Zewail City of Science, Technology and Innovation<br>University of Science and Technology<br>School of Computational Sciences and Artificial Intelligence</div>
  <div class="course">CSAI 202 - Fall 2026</div><div class="teamsmall">team 0001</div>
  <div class="center">
    <div class="cname">Introduction to Database Systems</div>
    <div class="pname">Campus Club &amp; Event Management System</div>
    <div class="rtitle">${title}</div>
    <div class="tno">Team Number: 0001</div>
  </div>
  <div class="members"><div class="mh">Team Members:</div>
    <table class="mt"><tr><td>Ammar Ahmed</td><td>202300877</td></tr><tr><td>Yasmin Badran</td><td>202505432</td></tr><tr><td>Amany Abdelazeem</td><td>202510255</td></tr></table>
    <div class="contact">Contact info:<br>s-ammar.maboud@zewailcity.edu.eg</div></div>
  <div class="date">${date}</div></section>`;

const CSS = `
@page { size: A4; margin: 17mm 15mm 15mm 15mm; }
@page landscape { size: A4 landscape; margin: 15mm 12mm 13mm 12mm; }
* { box-sizing: border-box; }
body { font-family: 'Segoe UI', Calibri, Arial, sans-serif; font-size: 10.2pt; color: #1d2733; line-height: 1.45; margin: 0; }
h1 { font-size: 17pt; color: #1f3b5c; border-bottom: 1.5px solid #1f3b5c; padding-bottom: 4px; margin: 0 0 10px; break-after: avoid; page-break-before: always; }
h1 span { color: #a5671b; margin-right: 12px; }
h2 { font-size: 12.5pt; color: #1f3b5c; margin: 16px 0 6px; break-after: avoid; }
h3 { font-size: 11pt; margin: 14px 0 4px; break-after: avoid; }
p { margin: 0 0 7px; } ul { margin: 0 0 8px; padding-left: 18px; } li { margin: 1px 0; }
table { width: 100%; border-collapse: collapse; margin: 6px 0 12px; font-size: 9pt; break-inside: auto; }
thead { display: table-header-group; } tr { break-inside: avoid; }
th { background: #1f3b5c; color: #fff; text-align: left; padding: 4px 6px; font-weight: 600; }
td { border-bottom: 1px solid #dde3ea; padding: 3.5px 6px; vertical-align: top; }
tbody tr:nth-child(even) td { background: #f6f8fa; }
code, .mono { font-family: Consolas, 'Courier New', monospace; font-size: 8.6pt; }
.note { background: #f3f6fa; border-left: 3px solid #5b84b1; padding: 7px 10px; margin: 8px 0 12px; }
.warn { background: #fff6e8; border-left: 3px solid #d9902b; padding: 7px 10px; margin: 8px 0 12px; }
.todo { background: #ffe9a8; font-weight: 600; padding: 0 3px; }
.kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin: 8px 0 12px; }
.kpis div { border: 1px solid #d5dde6; border-radius: 5px; padding: 6px 8px; } .kpis b { display: block; font-size: 15pt; color: #1f3b5c; }
.fig { text-align: center; margin: 4px 0 10px; } .fig img { max-width: 100%; max-height: 165mm; } .fig .cap { font-size: 8.6pt; color: #5b6673; font-style: italic; margin-top: 3px; }
.landscape { page: landscape; } .landscape h1 { page-break-before: always; }
.landscape .fig img { max-height: 158mm; }
.screen { margin-top: 10px; } .keep { break-inside: avoid; } .screen h3 { margin-bottom: 2px; }
.screen .meta { font-size: 8.6pt; color: #5b6673; margin-bottom: 4px; }
.shot { border: 1px solid #c9d2dc; margin: 4px 0 8px; break-inside: avoid; } .shot img { width: 100%; display: block; }
.part { page-break-before: always; padding-top: 70mm; text-align: center; }
.partletter { color: #a5671b; letter-spacing: 4px; font-weight: 600; } .parttitle { border: 0; font-size: 26pt; page-break-before: avoid; margin: 6px 0; }
.toc-title { page-break-before: always; } .toc-part { font-weight: 700; color: #1f3b5c; margin: 9px 0 3px; } .toc-row { padding: 1.5px 0 1.5px 8px; } .toc-row span { display: inline-block; width: 26px; color: #a5671b; }
.cover { text-align: center; page-break-after: always; }
.cover .uni { font-size: 12pt; line-height: 1.5; margin-top: 8mm; } .cover .course { margin-top: 10mm; font-size: 12pt; } .cover .teamsmall { font-size: 11pt; color: #444; }
.cover .center { margin-top: 30mm; } .cover .cname { font-size: 15pt; } .cover .pname { font-size: 22pt; font-weight: 700; color: #1f3b5c; margin: 6mm 0 4mm; }
.cover .rtitle { font-size: 15pt; } .cover .tno { margin-top: 8mm; font-size: 12pt; }
.cover .members { margin: 22mm auto 0; width: 110mm; text-align: left; } .cover .mh { font-weight: 600; margin-bottom: 2mm; }
.cover .mt td { border: 0; background: none !important; padding: 1.5mm 0; font-size: 11pt; } .cover .contact { margin-top: 5mm; }
.cover .date { margin-top: 40mm; font-size: 11pt; }
`;

// ---------------------------------------------------------------- shared data
const QUERY_AREAS = ['Accounts', 'Student', 'Club Leader', 'Faculty Advisor', 'Admin', 'Reports'];
const allQ = Object.values(queries.queries || queries).filter((q) => q && q.sql);
const qCount = Object.fromEntries(QUERY_AREAS.map((a) => [a, allQ.filter((q) => q.area === a).length]));
const ROWS = [['Users', 49, 'Accounts of all types (1 first admin + 48 sample accounts)'], ['Student', 40, 'Subclass rows'], ['Admin', 3, 'Subclass rows'],
  ['FacultyAdvisor', 6, 'Subclass rows'], ['Club', 16, '12 active, 1 suspended, 2 pending requests, 1 rejected'], ['Membership', 154, 'Applications, members and board roles'],
  ['Venue', 12, 'Including 1 retired venue'], ['VenueFacility', 28, 'Multivalued attribute'], ['Event', 38, '20 completed, 9 approved, 3 proposed, 4 rejected, 2 cancelled'],
  ['VenueBooking', 38, 'Confirmed, requested, rejected and cancelled bookings'], ['Registration', 615, 'With attendance of completed events'], ['Feedback', 194, 'Ratings 1-5 with comments'],
  ['Budget', 19, 'Fiscal years 2025 and 2026'], ['ExpenseRequest', 44, 'Pending, approved and rejected'], ['Announcement', 31, 'All audiences'],
  ['AnnouncementRead', 218, 'Read status'], ['AdvisorNote', 20, 'Notes, remarks and warnings']];
const ROLE_ORDER = ['Guest', 'First admin', 'Student', 'Club leader', 'Faculty advisor', 'Admin'];
const ROLE_TEXT = {
  Guest: 'Screens available before login.',
  'First admin': 'First login of the manually created admin account.',
  Student: 'Screens of a student (example account mariam.fawzy). The profile and password screens are shared by all user types.',
  'Club leader': 'Screens of a club leader (lina.sherif, President of the Robotics & AI Club). They appear in the menu for every club in which the student holds an active board role.',
  'Faculty advisor': 'Screens of a faculty advisor (dr.ahmed.samir, advisor of three clubs).',
  Admin: 'Screens of the student affairs office (mona.hassan).',
};
const slices = JSON.parse(fs.readFileSync(path.join(SRC, 'img', 'screens', 'slices.json'), 'utf8'));

function screensSection(d) {
  for (const role of ROLE_ORDER) {
    const list = manifest.filter((m) => m.role === role);
    if (!list.length) continue;
    d.h2(`${role} screens`);
    d.add(`<p>${ROLE_TEXT[role]}</p>`);
    for (const m of list) {
      const key = m.file.replace(/^\d+_/, '').replace(/\.png$/, '');
      const text = (screens[key] || ['']).map((t) => `<p>${esc(t)}</p>`).join('');
      const [first, ...rest] = (slices[m.file] || []).map((f) => `<div class="shot"><img src="${img('screens/' + f)}"></div>`);
      d.add(`<div class="screen"><div class="keep"><h3>Screen ${m.n} - ${esc(m.title)}</h3><div class="meta">URL: <span class="mono">${esc(m.url)}</span></div>${text}${first || ''}</div>${rest.join('')}</div>`);
    }
  }
}

function queriesTable() {
  const desc = {
    Accounts: 'Login, sign-up, subclass rows, profiles, password change',
    Student: 'Browse/search clubs and events, apply, register, feedback, activity points, announcements',
    'Club Leader': 'Members and roles, event proposals, venue requests, attendance, expenses, announcements, club statistics',
    'Faculty Advisor': 'Supervised clubs, event and expense decisions, notes, feedback and budget reports',
    Admin: 'Accounts, club requests, advisors, budgets, venues, bookings and conflicts, announcements, KPIs',
    Reports: 'Campus reports: engagement, events per month, categories, budgets, spending, venues, top students, majors',
  };
  return table(['Area', 'Statements', 'Covers'], [...QUERY_AREAS.map((a) => [a, qCount[a], desc[a]]), ['<b>Total</b>', `<b>${allQ.length}</b>`, '']]);
}

function runInstructions() {
  return `<ol>
<li>Install the .NET 10 SDK and MySQL 8.0+ (tested with MySQL 9.1 and 8.4).</li>
<li>In PowerShell, from the project folder, run <code>.\\database\\setup_database.ps1</code>. It asks for the MySQL root password (hidden), creates <code>CampusClubDB</code> with its sample data, creates the least-privilege account <code>campusclub_app</code> and writes <code>app\\.env</code>.</li>
<li>Run <code>cd app</code>, then <code>dotnet run</code>, and open <code>http://localhost:3000</code>.</li></ol>
${table(['Role', 'Username', 'Password'], [['First admin (must change the password at first login)', '<code>admin</code>', '<code>Admin@2026</code>'], ['Admin', '<code>mona.hassan</code>', '<code>Club@2026</code>'],
    ['Faculty advisor', '<code>dr.ahmed.samir</code>', '<code>Club@2026</code>'], ['Club leader (President, Robotics &amp; AI Club)', '<code>lina.sherif</code>', '<code>Club@2026</code>'], ['Student', '<code>mariam.fawzy</code>', '<code>Club@2026</code>']])}
<p>All sample accounts share the test password <code>Club@2026</code>. The sample data describes the first term of the academic year 2026/2027, up to December 2026.</p>`;
}

// ---------------------------------------------------------------- Phase 1
function phase1() {
  const d = new Doc();
  d.h1('Contents of this Submission');
  d.add(`<p>Project Phase 1 delivers the user interface of every screen, a copy of the database filled with sample data, and a .sql file with every query the application needs.</p>`);
  d.add(table(['Requirement (Project Phase 1)', 'Delivered as'], [
    ['Softcopy of fully developed GUI pages', `Folder <code>app/</code> (web application, ${manifest.length} screenshots in Section 5)`],
    ['Backup of the database with at least 30-40 tuples in major tables', '<code>database/backup/CampusClubDB_backup.sql</code> and the creation scripts in <code>database/mysql/</code> (Section 3)'],
    ['A .sql file with all necessary queries', `<code>database/mysql/03_application_queries.sql</code> - ${allQ.length} statements (Section 4)`],
    ['Report with all application screens and the functionality of each screen', 'This report (Section 5)']]));
  d.add(`<div class="note">The application is fully working: the screens of this report are connected to the database, and the complete logic is described in the Project Phase 2 report.</div>`);
  d.h1('Running the Application');
  d.add(runInstructions());
  d.h1('Database with Sample Data');
  d.add(`<p>The database <code>CampusClubDB</code> is created by <code>database/mysql/01_create_database.sql</code> (17 tables, 8 indexes, 15 triggers, 2 stored procedures, 5 views and the first admin account) and filled by <code>02_sample_data.sql</code>. The sample data is produced by a deterministic generator (<code>app/Tools/SampleData.cs</code>, run with <code>dotnet run -- generate-sample-data</code>) that inserts rows in an order that satisfies every trigger, so the data is consistent with all business rules: no overlapping confirmed bookings, no event above capacity, feedback only from attendees and no club above its budget.</p>`);
  d.add(table(['Table', 'Rows', 'Content'], ROWS.map((r) => [r[0], r[1], r[2]])));
  d.h1('Application Queries');
  d.add(`<p><code>database/mysql/03_application_queries.sql</code> lists the ${allQ.length} SQL statements of the application, grouped by user type and numbered Q001-Q${String(allQ.length).padStart(3, '0')}, each with a one-line description. It is generated from <code>app/Data/Queries.cs</code>, the single file from which the application runs every statement, so the file and the application cannot differ. Every <code>?</code> is a parameter bound by the database driver (prepared statement).</p>`);
  d.add(queriesTable());
  d.h1('Application Screens');
  d.add(`<p>Screens are organized by operation, not by table: each user type has its own menu, and the menu of a student shows one extra section for every club in which he/she is a leader. Names are shown everywhere instead of IDs. The screenshots were taken from the running application connected to MySQL 9.1 with the sample data.</p>`);
  screensSection(d);
  return d;
}

// ---------------------------------------------------------------- Phase 2 (final)
function phase2() {
  const d = new Doc();
  const fn = (s) => s; // placeholder for readability
  d.h1('Deliverables Checklist');
  d.add(table(['Requirement (Project Phase 2)', 'Where'], [
    ['Softcopy of the project (.zip): logic fully developed + input data validation', '<code>app/</code>; validation in Section 17'],
    ['Layers fully integrated', 'Section 13 (architecture) and Section 23 (end-to-end tests)'],
    ['Database creation scripts with ready sample data', '<code>database/mysql/01_create_database.sql</code>, <code>02_sample_data.sql</code>, <code>database/setup_database.ps1</code>; SQL Server version in <code>database/sqlserver/</code>'],
    ['Project demo video (5 minutes max)', '<code>CSAI202_F26_T0001_DemoVideo.mp4</code>: 3 min 20 s walkthrough of all user types (timeline: <code>docs/demo_video_script.md</code>)'],
    ['All delivered reports in one document: analysis, design, implementation', 'Parts A, B and C of this report'],
    ['Workload distribution for the entire project', 'Section 25'],
    ['User support (15%)', 'Section 16'], ['Functionality (50%)', 'Sections 21, 22 and 23'], ['Reporting facility (20%)', 'Section 19'], ['GUI (15%)', 'Sections 20 and 22']]));

  // ---------------- Part A
  d.partTitle('A', 'Analysis', 'Problem definition, users and functionalities (from the project proposal)');
  d.h1('Problem Definition');
  d.add(`<p>Student clubs are a central part of campus life, yet at most universities they are still run through scattered paper forms, chat groups and private spreadsheets. Membership lists are duplicated and out of date, event proposals and expense requests are approved by e-mail with no audit trail, two clubs can book the same hall for the same hour, events are over-subscribed beyond the room capacity, and the administration has no reliable picture of how the yearly club budget is spent or how engaged students are.</p>
<p>The Campus Club &amp; Event Management System keeps all club-related data in one relational database accessed through a web application. Students discover clubs, apply for membership, register for events and rate them. Club leaders manage their members, propose events, book venues and request funds. Faculty advisors approve events and expenses for the clubs they supervise, and the student affairs administration approves new clubs, allocates budgets, manages venues and monitors campus-wide engagement.</p>
<p>The database therefore has to (1) represent four kinds of users with different privileges, (2) model the life-cycle of clubs, memberships, events, bookings and expenses with their approval workflows, (3) enforce real-world rules in the database itself - no overlapping venue bookings, event capacity limits, one budget per club per year with a hard spending ceiling, feedback only from attendees - and (4) supply the data for statistical and managerial reports.</p>`);
  d.h1('System Users and Privileges');
  d.add(`<p>Admin, Student and Faculty Advisor are account types; Club Leader is a role a student holds inside a specific club. Every user can log in, log out and change his/her password.</p>`);
  d.add(table(['User', 'Who', 'Account creation'], [
    ['Admin', 'University administration / student affairs office', 'The first admin is created by the database script; every other admin is created by an admin in the application'],
    ['Club Leader', 'A student with an active board role (President, Vice-President, Treasurer, Secretary) in a club', 'Not a separate account: privileges apply only to the club(s) where the student holds the role'],
    ['Student', 'Any enrolled student', 'Signs up through the application'],
    ['Faculty Advisor', 'A faculty member supervising one or more clubs', 'Created by an admin']]));
  d.h2('Access-privilege matrix');
  d.add(`<p>C = create, R = read, U = update, D = deactivate / cancel / remove, A = approve or reject.</p>`);
  d.add(table(['Data', 'Admin', 'Club Leader', 'Student', 'Faculty Advisor'], [
    ['User accounts', 'C R U D', 'R U (own)', 'C (sign-up) R U (own)', 'R U (own)'], ['Club', 'R U A D', 'R U (own club)', 'C (request) R', 'R (supervised)'],
    ['Membership', 'R', 'R U A D', 'C R D (own)', 'R'], ['Event', 'R', 'C R U D', 'R', 'R A'], ['Venue / facilities', 'C R U D', 'R', 'R', 'R'],
    ['Venue booking', 'R U A', 'C R D', '-', 'R'], ['Registration / attendance', 'R', 'R U (attendance)', 'C R D (own)', 'R'], ['Feedback', 'R', 'R', 'C R (own)', 'R'],
    ['Budget', 'C R U', 'R (own club)', '-', 'R'], ['Expense request', 'R', 'C R', '-', 'R A'], ['Announcement', 'C R', 'C R (own club)', 'R (mark read)', 'R'],
    ['Advisor note / warning', 'R', 'R (own club)', '-', 'C R'], ['Reports', 'campus-wide', 'own club', 'personal', 'supervised clubs']]));
  d.h1('Functionalities per User Type');
  const F = proposalFunctions();
  for (const [role, list] of Object.entries(F)) {
    d.h2(role);
    d.add(`<ol>${list.map((f) => `<li>${f[0]}</li>`).join('')}</ol>`);
  }
  d.h1('Real-World Entities');
  d.add(`<p>The proposal identified 14 real-world entities: User (super entity), Student, Admin and Faculty Advisor (sub entities), Club, Membership, Event, Venue, Venue Booking, Registration, Budget, Expense Request, Feedback and Announcement. They were refined in the design phase (Sections 6 and 7): Membership, Registration and Feedback became M:N relationships with attributes, Budget became a weak entity of Club, and Advisor Note was added for the advisors' notes and warnings.</p>`);

  // ---------------- Part B
  d.partTitle('B', 'Design', 'ER diagram, mapping, relational schema and integrity rules (from the design phase reports)');
  d.h1('Entities');
  d.add(table(['#', 'Entity', 'Type', 'Description'], [
    [1, 'USER', 'Strong, superclass', 'Any person with an account: credentials, name, contact data, account status. Specialized into STUDENT, ADMIN and FACULTY_ADVISOR.'],
    [2, 'STUDENT', 'Subclass of USER', 'An enrolled student. Joins clubs, registers for and rates events, reads announcements. With an active board role he/she is a Club Leader.'],
    [3, 'ADMIN', 'Subclass of USER', 'Student affairs staff: approves clubs, allocates budgets, manages venues and bookings, creates other admins.'],
    [4, 'FACULTY_ADVISOR', 'Subclass of USER', 'Supervises clubs, approves events and expenses, writes notes and warnings.'],
    [5, 'CLUB', 'Strong', 'A student organization: Pending request, Active after approval, later Suspended or Closed.'],
    [6, 'EVENT', 'Strong', 'An activity organized by one club: Proposed, Approved/Rejected by the advisor, then Completed or Cancelled. Its capacity limits registrations.'],
    [7, 'VENUE', 'Strong', 'A bookable place with capacity and facilities; retired venues are kept but cannot be booked.'],
    [8, 'VENUE_BOOKING', 'Strong', 'Reservation of one venue for one event in a time slot; confirmed bookings of a venue never overlap.'],
    [9, 'BUDGET', 'Weak (owner CLUB)', 'Funds of a club for one fiscal year; identified by the club and the partial key FiscalYear.'],
    [10, 'EXPENSE_REQUEST', 'Strong', 'A request to spend money from a club budget for an event; decided by the advisor with a justification.'],
    [11, 'ANNOUNCEMENT', 'Strong', 'A message from an admin (university-wide) or a club leader (club members or event registrants).'],
    [12, 'ADVISOR_NOTE', 'Strong', 'A note, remark or formal warning from an advisor about a supervised club.']]));
  d.h1('Relationships');
  d.add(`<p>USER is specialized into STUDENT, ADMIN and FACULTY_ADVISOR; the specialization is disjoint and total. The 24 relationship types are:</p>`);
  d.add(table(['#', 'Relationship', 'Entities', 'Card.', 'Attributes'], relationships().map((r, i) => [`R${i + 1}`, ...r])));
  d.h1('Assumptions and Restrictions');
  d.add(table(['Area', 'Assumption / restriction'], [
    ['Accounts', 'Every account is exactly one of Student, Admin or Faculty Advisor. Usernames and e-mails are unique; passwords are stored as hashes. Only the first admin is created manually.'],
    ['Clubs', 'A club starts as a founding request and becomes Active when an admin approves it; the founder becomes President. A club has at most one advisor and at most one active President at a time.'],
    ['Events', 'Organized by one club and approved by that club\'s advisor before students can register. Capacity > 0 and the end is after the start. Cancelled events are kept for history.'],
    ['Venues and bookings', 'Two confirmed bookings of a venue never overlap; a retired venue cannot be booked; the event capacity must not exceed the venue capacity; the booking slot covers the whole event. An override marks the old booking Overridden.'],
    ['Registration', 'One registration per student per event; active registrations never exceed the capacity; attendance is recorded by a club leader after the event.'],
    ['Feedback', 'Only attendees rate an event, once, with an integer from 1 to 5.'],
    ['Budgets and expenses', 'At most one budget per club per fiscal year (September-August, named by its starting year). Expenses are charged to the budget of the club organizing the event; approved expenses never exceed the allocation, and an allocation cannot go below approved spending. Amounts are in EGP.'],
    ['Announcements', 'Exactly one audience: everyone, all students or all club leaders (admins), or the members of one club or registrants of one event (club leaders).'],
    ['Derived data', 'MemberCount, RegisteredCount, AverageRating, SpentAmount and ActivityPoints are computed by views, never stored. ActivityPoints = 10 x attended events + 5 x feedback + 20 x active board roles.']]));
  d.add('<div class="landscape">');
  d.h1('ER Diagram');
  d.add(`<div class="fig"><img src="${img('er_diagram.png')}"><div class="cap">Figure 1 - Final approved ER diagram (Chen / EER notation). The attributes of every entity are listed in the data dictionary of the design phase report.</div></div>`);
  d.add('</div>');
  d.h1('Mapping the ER Diagram to Relations');
  d.add(table(['Step (textbook algorithm)', 'Result'], [
    ['1. Strong entities', 'Users, Club, Event, Venue, VenueBooking, ExpenseRequest, Announcement, AdvisorNote'],
    ['2. Weak entities', 'Budget (ClubID, FiscalYear), FK ClubID to Club'],
    ['3./4. 1:1 and 1:N relationships', 'Foreign keys on the N side, relationship attributes moved with them (e.g. Club.AdvisorID + AdvisorAssignedDate, Event.ApprovedByAdvisorID + decision date and comment)'],
    ['5. M:N relationships', 'Membership (MEMBER_OF), Registration (REGISTERS_FOR), Feedback (RATES), AnnouncementRead (READS)'],
    ['6. Multivalued attributes', 'VenueFacility (VenueID, Facility)'],
    ['8A. Specialization', 'One relation per subclass (Student, Admin, FacultyAdvisor) whose primary key UserID is also a foreign key to Users; UserType is the discriminator'],
    ['Recursive relationship', 'Admin.CreatedByAdminID references Admin (CREATES_ADMIN)']]));
  d.add('<div class="landscape">');
  d.h1('Relational Schema');
  d.add(`<div class="fig"><img src="${img('schema_diagram.png')}"><div class="cap">Figure 2 - Relational schema of CampusClubDB (17 relations; arrows go from foreign keys to the referenced primary keys). Columns added during implementation are listed in Section 14.2.</div></div>`);
  d.add('</div>');
  d.h1('Integrity Constraints and Business Rules');
  d.add(table(['Business rule', 'Enforced by'], [
    ['Unique usernames, e-mails, student numbers, staff numbers, club and venue names', 'UNIQUE constraints'],
    ['Valid status values, categories, roles, ratings, positive amounts and capacities, end after start', 'CHECK constraints'],
    ['At most one active President per club', 'Unique index on a generated column (MySQL) / filtered unique index (SQL Server)'],
    ['One budget per club per year; expenses only against an existing budget', 'Primary key (ClubID, FiscalYear); composite FK ExpenseRequest(ClubID, FiscalYear)'],
    ['Announcement targets exactly one consistent audience', 'CK_Announcement_Target'],
    ['Subclass rows match the account type; type cannot change; only the first admin has no creator', 'Triggers on Student, Admin, FacultyAdvisor, Users'],
    ['No overlapping confirmed bookings; retired venues; venue capacity; slot covers the event', 'Triggers on VenueBooking (procedure sp_CheckBooking)'],
    ['Registration only for approved events and within capacity; attendance kept once rated', 'Triggers on Registration'],
    ['Feedback only from attendees', 'Trigger on Feedback'],
    ['Budget ceiling; expense from a board member, charged to the organizing club, reviewed by its advisor', 'Triggers on ExpenseRequest (procedure sp_CheckExpense)'],
    ['Allocation not below approved spending', 'Trigger on Budget'],
    ['Only active clubs create events; only the club\'s advisor decides events and writes notes', 'Triggers on Event and AdvisorNote'],
    ['Derived attributes always correct', 'Views vw_StudentActivityPoints, vw_EventStatistics, vw_ClubSummary, vw_BudgetUtilization, vw_VenueUsage']]));
  d.h2('Normalization');
  d.add(`<p><b>1NF.</b> All attributes are atomic: composite attributes were flattened and the multivalued Facilities moved to VenueFacility. <b>2NF.</b> In the relations with composite keys every non-key attribute depends on the whole key. <b>3NF / BCNF.</b> Every determinant is a candidate key; descriptive data is not repeated in referencing tables and derived values are computed by views. <b>Controlled redundancy.</b> ExpenseRequest keeps ClubID (EventID determines it) because it is part of the composite foreign key to Budget; a trigger guarantees it always equals the event's club, so no update anomaly is possible.</p>`);

  // ---------------- Part C
  d.partTitle('C', 'Implementation', 'Project Phase 1 and Project Phase 2');
  d.h1('Architecture and Technology');
  d.add(`<p>The system is a three-layer web application. Every request passes through all three layers, and every rule that protects the data is enforced in the database layer, so it holds even if the application has a defect.</p>`);
  d.add(table(['Layer', 'Implementation'], [
    ['Presentation', 'Server-rendered HTML pages (Razor views, 38 pages) with one stylesheet; works in any browser, no client framework. Folders <code>app/Views</code>, <code>app/wwwroot</code>.'],
    ['Application logic', 'C# on ASP.NET Core MVC. One controller per user type (<code>Auth</code>, <code>Account</code>, <code>Student</code>, <code>Leader</code>, <code>Advisor</code>, <code>Admin</code>), session-based authentication, role guards (<code>[Guard]</code> filter), input validation (<code>app/Infrastructure/Check.cs</code>).'],
    ['Data access', '<code>app/Data/Queries.cs</code> holds every SQL statement by name; <code>app/Data/Db.cs</code> runs them with bound parameters through a connection pool, wraps multi-step operations in transactions and turns database errors into readable messages.'],
    ['Database', 'MySQL 9.1 (also tested on 8.4): tables, constraints, triggers, stored procedures and views from <code>database/mysql/01_create_database.sql</code>.']]));
  d.add(table(['Component', 'Version', 'Use'], [['C#', '14', 'Programming language'], ['.NET', '10', 'Runtime'], ['ASP.NET Core MVC', '10', 'Web framework: controllers, routing, sessions'], ['Razor', '10', 'HTML views (escapes output by default)'],
    ['MySqlConnector', '3.0', 'MySQL driver, prepared statements, TLS'], ['BCrypt.Net-Next', '4.2', 'Password hashing (cost 10)'], ['MySQL', '9.1 / 8.4', 'Database server']]));
  d.add(`<div class="warn"><b>Database engine.</b> The requirements name Microsoft SQL Server. SQL Server was not available on the team's machines, so the application runs on MySQL, which implements the same relational design. The SQL Server version of the schema and sample data is delivered in <code>database/sqlserver/</code>; it mirrors the tested MySQL scripts but was not executed in this phase because no SQL Server instance was available.</div>`);
  d.h1('Database Implementation');
  d.add(`<div class="kpis"><div><b>17</b>tables</div><div><b>15</b>triggers + 2 procedures</div><div><b>5</b>views</div><div><b>${allQ.length}</b>application queries</div></div>`);
  d.h2('Database objects');
  d.add(table(['Object', 'Count', 'Notes'], [['Tables', 17, '34 foreign keys, 30 CHECK constraints, 7 UNIQUE constraints'], ['Indexes', 8, 'Plus the primary-key and unique indexes; one unique index enforces the single active President'],
    ['Triggers', 15, 'BEFORE triggers that raise SQLSTATE 45000 with a message shown to the user'], ['Stored procedures', 2, 'sp_CheckBooking and sp_CheckExpense, shared by the INSERT and UPDATE triggers'], ['Views', 5, 'Derived attributes and report data'], ['Bootstrap row', 1, 'The first admin account (username admin, must change the password)']]));
  d.h2('Refinements made during implementation');
  d.add(table(['Change', 'Reason'], [
    ['Users.MustChangePassword', 'Forces the first admin and every admin-created account to replace the temporary password at the first login'],
    ['Event.CreatedByStudentID', 'Records which club leader proposed the event'],
    ['VenueBooking.RequestedByStudentID', 'Records which club leader asked for the venue'],
    ['New triggers', 'Only the club\'s advisor decides events/expenses and writes notes; only board members submit expenses; only the first admin has no creator; account type is fixed; a booking covers the whole event; capacity changes respect registrations and venue; attendance kept once rated; only active clubs create events'],
    ['View vw_VenueUsage', 'Venue usage report (confirmed bookings and booked hours)'],
    ['Generated column Membership.PresidentOfClubID', 'MySQL has no filtered index; a UNIQUE index on this column allows one active President per club']]));
  d.h2('Triggers');
  d.add(table(['Trigger', 'Rule'], [
    ['trg_Student_Subtype, trg_Admin_Subtype, trg_FacultyAdvisor_Subtype', 'Subclass row matches Users.UserType; only the first admin can have no creating admin'],
    ['trg_Users_TypeFixed', 'The type of an existing account cannot change'],
    ['trg_Event_Insert', 'Only active clubs can create events'],
    ['trg_Event_Update', 'Only the club\'s current advisor decides; capacity not below registrations nor above the booked venue'],
    ['trg_VenueBooking_Insert / _Update', 'No overlapping confirmed bookings; no retired venue; event fits the venue; slot covers the event'],
    ['trg_Registration_Insert / _Update', 'Approved events only; never above capacity; attendance kept once the student rated the event'],
    ['trg_Feedback_Insert', 'Feedback only from attendees'],
    ['trg_ExpenseRequest_Insert / _Update', 'Submitted by a board member; charged to the organizing club; reviewed by its advisor; budget ceiling'],
    ['trg_Budget_NotBelowSpent', 'Allocation cannot go below approved expenses'],
    ['trg_AdvisorNote_Insert', 'Only the club\'s current advisor writes notes']]));
  d.h2('Views');
  d.add(table(['View', 'Provides'], [['vw_StudentActivityPoints', 'Attended events, feedback, board roles and activity points per student'], ['vw_EventStatistics', 'Registered and attended counts, attendance rate, average rating per event'],
    ['vw_ClubSummary', 'Member count, event count and last event per club'], ['vw_BudgetUtilization', 'Spent, pending, remaining and utilization per club and fiscal year'], ['vw_VenueUsage', 'Confirmed bookings and booked hours per venue']]));
  d.h2('Sample data');
  d.add(table(['Table', 'Rows', 'Content'], ROWS.map((r) => [r[0], r[1], r[2]])));
  d.h1('Application Queries');
  d.add(`<p>All ${allQ.length} statements are kept in <code>app/Data/Queries.cs</code> and exported, grouped by user type, to <code>database/mysql/03_application_queries.sql</code>. User input is always passed as a bound parameter, never concatenated into SQL.</p>`);
  d.add(queriesTable());
  d.h1('User Support');
  d.add(table(['Requirement', 'Implementation'], [
    ['Different types of users', 'Admin, Faculty Advisor and Student accounts (subclasses of Users), plus the Club Leader role per club; each has its own menu and screens'],
    ['No hard-coded passwords; user data in a DB table', 'Accounts in Users and the subclass tables; passwords stored only as bcrypt hashes; the database account and session secret are read from <code>app/.env</code>, generated by the setup script'],
    ['Username and password for each user', 'Unique username per account; login screen (Screen 1)'],
    ['Sign up, login, logout, change password', 'Screens 2, 1, the Log out button, Screen 15'],
    ['Only the first admin created manually; he can change his password', 'The creation script inserts one admin with a temporary password and MustChangePassword = 1; the first login forces a new password (Screen 4); admins create admins and advisors in the application (Screens 32-33)'],
    ['Passwords encrypted', 'bcrypt with cost 10 and a per-password salt'],
    ['Names instead of IDs', 'Every list and form shows names (clubs, students, venues, advisors); IDs appear only in URLs'],
    ['Screens by operation, not by table', 'Menus are organized by task (e.g. one event page combines event, booking, attendance, expenses and notifications)']]));
  d.h1('Input Validation');
  d.add(`<p>Input is validated in three layers, so that the user gets an immediate hint, the server never trusts the browser, and the database rejects anything that breaks a rule:</p>`);
  d.add(table(['Layer', 'What is checked', 'What the user sees'], [
    ['Browser', 'Required fields, lengths, e-mail format, number ranges, date-time pickers, patterns (student number, username)', 'The browser marks the field before the form is sent'],
    ['Server (<code>Check</code> class)', 'Every field again: required, length, e-mail, integer and money ranges, allowed values, dates in the future and end after start, password strength (8+ characters, letters and digits) and confirmation; ownership and role of every action (e.g. a leader manages only his/her club, an advisor decides only for supervised clubs)', 'A message above the form; the values already typed are kept'],
    ['Database', 'CHECK, UNIQUE, foreign keys and the 15 triggers', 'The trigger message (e.g. "Venue time conflict: an overlapping confirmed booking already exists.") or a readable message for duplicates and missing references']]));
  d.h1('Security');
  d.add(ul([
    'Passwords hashed with bcrypt; a wrong login does not reveal whether the username exists; deactivated accounts cannot log in.',
    'The session is regenerated at login; the cookie is HttpOnly and SameSite=Strict and expires after 4 hours; actions that change data use POST.',
    'The application connects as <code>campusclub_app</code>, limited to SELECT, INSERT, UPDATE, DELETE and EXECUTE on CampusClubDB: it cannot change the schema or read other databases. The connection is encrypted (TLS).',
    'Every statement uses bound parameters (no SQL injection); every value written into a page is HTML-escaped (no script injection).',
    'Every page checks the role, and every club-level page checks that the user leads or advises that club; other users get "Not allowed".']));
  d.h1('Reporting Facility');
  d.add(table(['Report', 'User', 'Type'], [
    ['Club engagement (members, events, attendance rate, rating, budget used)', 'Admin', 'Managerial'], ['Events and registrations per month', 'Admin', 'Statistical'],
    ['Attendance and rating by event category', 'Admin', 'Statistical'], ['Budget allocated vs spent per club (per fiscal year)', 'Admin', 'Managerial'],
    ['Spending by expense category', 'Admin', 'Managerial'], ['Venue usage (bookings, booked hours)', 'Admin', 'Managerial'],
    ['Most active students (activity points)', 'Admin', 'Statistical'], ['Participation by major', 'Admin', 'Statistical'],
    ['Dashboard KPIs (active clubs, students in clubs, attendance, rating, budget)', 'Admin', 'Managerial'],
    ['Feedback, attendance and budget consumption of supervised clubs', 'Faculty advisor', 'Detailed'],
    ['Club statistics: member growth, rating distribution, attendance per event, budget use', 'Club leader', 'Detailed'],
    ['Personal activity points, rank and participation history', 'Student', 'Detailed']]));
  d.add(`<p>Reports are computed live from the views and report queries (Q-numbers in the Reports group of the queries file), can be filtered by fiscal year and printed from the browser.</p>`);
  d.h1('GUI Design');
  d.add(ul(['One consistent layout: a menu per user type on the left, with an icon for every item and the current page highlighted, and the page on the right; the signed-in user is shown at the bottom of the menu.',
    'The login and sign-up pages explain what each user type can do. Summary figures are shown as cards at the top of every home page.',
    'Status values are shown as coloured badges (Pending, Approved, Confirmed, Rejected, ...); progress bars show budget use, attendance and occupancy.',
    'Every action confirms its result with a message; destructive actions (cancel, remove, deactivate, retire, override) ask for confirmation first.',
    'Lists can be searched, filtered and sorted where they grow (clubs, events, users); empty lists explain what to do.',
    'Forms keep the typed values when validation fails; dates use date-time pickers; choices use drop-down lists, never free-typed IDs.',
    'The layout adapts to narrow screens, and the reports page has a print layout.']));
  d.h1('Functionality Coverage');
  d.add(`<p>Every functionality listed in the project proposal and where it is implemented:</p>`);
  const rows = [];
  for (const [role, list] of Object.entries(F)) list.forEach((f, i) => rows.push([`${role} ${i + 1}`, f[0], f[1]]));
  d.add(table(['#', 'Functionality (proposal)', 'Screen(s)'], rows));
  d.h1('Application Screens');
  d.add(`<p>The ${manifest.length} screenshots below were taken from the running application connected to MySQL 9.1 with the sample data, grouped by user type.</p>`);
  screensSection(d);
  d.h1('Testing');
  const results = fs.existsSync(path.join(SRC, 'test_results.txt')) ? fs.readFileSync(path.join(SRC, 'test_results.txt'), 'utf8') : '';
  const passed = (results.match(/(\d+)\/(\d+) checks passed/) || [])[0] || '';
  d.add(`<p>An automated end-to-end test (<code>tests/SmokeTest</code>, a C# console program run with <code>dotnet run --project tests/SmokeTest</code>) drives the application over HTTP exactly as a browser does: it signs in as every user type, opens every screen and runs the main workflows, including the cases that must be refused. Result on a fresh copy of the database, through the least-privilege account: <b>${esc(passed)}</b>.</p>`);
  d.add(table(['Area', 'What is checked'], [
    ['Accounts', 'Forced password change of the first admin; wrong password; access without login; sign-up with weak password and duplicate username; deactivated user cannot log in'],
    ['Admin', 'Every admin page; create admin and advisor (who must change the password); approve a club (founder becomes President); decide twice refused; assign advisor; allocate budget; budget below spending refused; invalid amount refused; add venue with facilities; publish announcement; deactivate / reactivate account'],
    ['Club leader', 'Every leader page; access to another club refused; propose event; invalid dates refused; request venue; submit expense; publish announcement; update profile; accept application; second President refused; assign role; President cannot step down without a successor'],
    ['Faculty advisor', 'Every advisor page; other clubs refused; reject without comment refused; approve event and expense; write note; note for another club refused'],
    ['Admin bookings', 'Reject without reason refused; confirm booking'],
    ['Student', 'Every student page; leader pages refused; register, double registration refused, cancel, register again; full event refused by the capacity trigger; feedback; feedback from non-attendee refused; club request; apply and withdraw; mark announcements read'],
    ['Notifications', 'Cancelling an event delivers a notice to every registered student']]));
  d.add(`<p>In addition, all ${allQ.length} parameterized statements were prepared on MySQL 8.4 to validate every table and column name, every screen was opened for each user type on MySQL 9.1, and the setup script was run on a clean server.</p>`);
  d.h2('Defects found and fixed during testing');
  d.add(table(['Defect', 'Fix'], [
    ['A user who had to change the password was redirected in a loop (the exemption compared only part of the request path)', 'Compare the full request URL'],
    ['The "password changed" message was lost after a second redirect', 'Redirect straight to the home page of the role'],
    ['A President could change his/her own role to another board role, leaving the club without a President', 'Refuse any change of the own President role until another President is named'],
    ['The club page selected a column that the statistics view does not expose', 'Join the Event table for the end time'],
    ['Event filters compared a date with an empty string, which MySQL strict mode rejects', 'Pass NULL for an empty filter'],
    ['The first database login after a server restart failed (caching_sha2_password needs an encrypted connection)', 'The application connects over TLS']]));
  d.h1('Delivered Files and How to Run');
  d.add(table(['Path', 'Contents'], [
    ['<code>app/</code>', 'Web application source in C# (ASP.NET Core); <code>tests/</code> holds the end-to-end test'], ['<code>database/mysql/</code>', 'Creation script, sample data, application queries'],
    ['<code>database/sqlserver/</code>', 'The same schema and sample data in T-SQL'], ['<code>database/setup_database.ps1</code>', 'One-step setup on MySQL'],
    ['<code>database/backup/CampusClubDB_backup.sql</code>', 'Full backup (mysqldump) of the database with sample data, triggers, procedures and views'],
    ['<code>docs/</code>', 'This report, the Project Phase 1 report, the screenshots, the demo video and its timeline'], ['<code>README.md</code>', 'Setup and run instructions']]));
  d.add(runInstructions());
  d.h1('Workload Distribution');
  const filled = (v) => (v && String(v).trim() ? esc(v) : '<span class="todo">to be completed by the team</span>');
  d.add(table(['Phase', 'Task', 'Done by'], workload.tasks.map((t) => [t.phase, esc(t.task), filled(t.by)])));
  d.add(table(['Team member', 'Share of the total work'], workload.members.map((m) => [esc(m), filled(workload.share[m])])));
  void fn;
  return d;
}

function proposalFunctions() {
  return {
    Admin: [['Create other admin accounts and activate or deactivate user accounts', '31, 32, 33'], ['Review, approve or reject requests to found new clubs', '30, 34, 35'],
      ['Assign and reassign faculty advisors to clubs', '34, 36'], ['Allocate the annual budget of each club and adjust it', '36, 37'], ['Add, edit and retire venues, including capacity and facilities', '38, 39'],
      ['Monitor venue bookings, resolve conflicts or override a booking', '30, 40'], ['View campus-wide engagement reports', '30, 42'], ['View budget reports (allocated vs spent per club and per category)', '37, 42'],
      ['Suspend or close a club that violates regulations', '36'], ['Publish university-wide announcements', '41']],
    'Club Leader': [['Update the club profile', '24'], ['Review membership applications and accept or reject applicants', '17'], ['Assign board roles and remove members', '17'],
      ['Create an event proposal', '19'], ['Request a venue for an event and track the booking status', '16, 18, 20'], ['Submit expense requests linked to an event and track their status', '20, 21'],
      ['Record actual attendance after an event', '16, 20'], ['Post announcements to the club\'s members', '22'], ['View club performance statistics', '16, 23'], ['Cancel or reschedule an event and notify registered students', '20']],
    Student: [['Sign up, log in, log out and change password', '1, 2, 15'], ['Search and browse clubs by name, category or activity level', '6'], ['Apply to join a club and withdraw an application or membership', '7'],
      ['Browse upcoming events and filter by date, club or category', '9'], ['Register for an event (subject to capacity) and cancel the registration', '9, 10'], ['Rate and give feedback on events attended', '5, 11'],
      ['View personal participation history', '12'], ['View activity points', '5, 12'], ['Receive and read announcements', '5, 13']],
    'Faculty Advisor': [['View the supervised clubs with members and activity summary', '25, 26'], ['Approve or reject event proposals', '27'], ['Approve or reject expense requests with justification', '28'],
      ['Review event feedback and ratings', '11, 29'], ['Review club performance reports and add remarks', '26, 29'], ['Monitor budget consumption against the allocation', '26, 28, 29'], ['Send notes or warnings to club leaders', '26']],
  };
}

function relationships() {
  return [['CREATES_ADMIN (recursive)', 'ADMIN - ADMIN', '1:N', '-'], ['FOUNDS', 'STUDENT - CLUB', '1:N', '-'], ['APPROVES_CLUB', 'ADMIN - CLUB', '1:N', 'DecisionDate'],
    ['ADVISES', 'FACULTY_ADVISOR - CLUB', '1:N', 'AssignedDate'], ['MEMBER_OF', 'STUDENT - CLUB', 'M:N', 'Role, MembershipStatus, ApplicationDate, JoinDate'], ['ORGANIZES', 'CLUB - EVENT', '1:N', '-'],
    ['APPROVES_EVENT', 'FACULTY_ADVISOR - EVENT', '1:N', 'DecisionDate, Comment'], ['REGISTERS_FOR', 'STUDENT - EVENT', 'M:N', 'RegisteredAt, RegistrationStatus, AttendanceStatus'],
    ['RATES', 'STUDENT - EVENT', 'M:N', 'Rating, Comment, SubmittedAt'], ['HAS_BOOKING', 'EVENT - VENUE_BOOKING', '1:N', '-'], ['RESERVES', 'VENUE - VENUE_BOOKING', '1:N', '-'],
    ['HANDLES_BOOKING', 'ADMIN - VENUE_BOOKING', '1:N', 'HandledAt, AdminNote'], ['HAS_BUDGET (identifying)', 'CLUB - BUDGET', '1:N', '-'], ['ALLOCATES', 'ADMIN - BUDGET', '1:N', '-'],
    ['INCURS', 'EVENT - EXPENSE_REQUEST', '1:N', '-'], ['CHARGED_TO', 'BUDGET - EXPENSE_REQUEST', '1:N', '-'], ['SUBMITS', 'STUDENT - EXPENSE_REQUEST', '1:N', '-'],
    ['REVIEWS_EXPENSE', 'FACULTY_ADVISOR - EXPENSE_REQUEST', '1:N', 'DecisionDate, Justification'], ['POSTS', 'USER - ANNOUNCEMENT', '1:N', '-'], ['PUBLISHED_FOR', 'CLUB - ANNOUNCEMENT', '1:N', '-'],
    ['CONCERNS', 'EVENT - ANNOUNCEMENT', '1:N', '-'], ['READS', 'STUDENT - ANNOUNCEMENT', 'M:N', 'ReadAt'], ['WRITES_NOTE', 'FACULTY_ADVISOR - ADVISOR_NOTE', '1:N', '-'], ['ABOUT', 'CLUB - ADVISOR_NOTE', '1:N', '-']];
}

// ---------------------------------------------------------------- build
async function render(browser, doc, title, file) {
  const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><title>${title}</title><style>${CSS}</style></head><body>
${cover(title, 'December 9, 2026')}${doc.tocHtml()}${doc.parts.join('\n')}</body></html>`;
  const htmlFile = path.join(SRC, path.basename(file, '.pdf') + '.html');
  fs.writeFileSync(htmlFile, html);
  const page = await browser.newPage();
  await page.goto('file:///' + htmlFile.replace(/\\/g, '/'), { waitUntil: 'load' });
  await page.pdf({ path: file, format: 'A4', printBackground: true, preferCSSPageSize: true });
  await page.close();
  execFileSync('python', ['-I', path.join(SRC, 'stamp_pdf.py'), file, title], { stdio: 'inherit' });
}

(async () => {
  execFileSync('python', ['-I', path.join(SRC, 'slice_screens.py'), path.join(DOCS, 'screenshots'), path.join(SRC, 'img', 'screens')], { stdio: 'inherit' });
  const browser = await chromium.launch({ channel: 'msedge', headless: true });
  await render(browser, phase1(), 'Project Phase 1 Report - Application Screens', path.join(DOCS, 'CSAI202_F26_T0001_ProjectPhase1.pdf'));
  await render(browser, phase2(), 'Final Project Report', path.join(DOCS, 'CSAI202_F26_T0001_ProjectPhase2.pdf'));
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
