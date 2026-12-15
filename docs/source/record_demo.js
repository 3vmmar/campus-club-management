/*
 * Records the demo video: a real browser session through every user type, with captions.
 * Run it against a FRESH copy of the database (it changes data), e.g. a test server.
 * Usage: node docs/source/record_demo.js <base url> <output.webm>
 * Needs playwright-core (PLAYWRIGHT_CORE) and Microsoft Edge.
 */
const fs = require('fs');
const path = require('path');
const { chromium } = require(process.env.PLAYWRIGHT_CORE || 'playwright-core');

const BASE = process.argv[2] || 'http://localhost:3006';
const OUT = path.resolve(process.argv[3] || 'demo.webm');
const W = 1366, H = 768;
const PASS = 'Club@2026';
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

const OVERLAY = `
(() => {
  const css = '#demo-cap{position:fixed;left:50%;bottom:22px;transform:translateX(-50%);max-width:1000px;z-index:99999;background:rgba(13,22,38,.92);color:#fff;'
    + 'font:500 19px/1.45 "Segoe UI",sans-serif;padding:12px 22px;border-radius:12px;box-shadow:0 8px 28px rgba(0,0,0,.35);text-align:center;pointer-events:none}'
    + '#demo-cap b{color:#8db8ff;font-weight:600}#demo-cap:empty{display:none}'
    + '.demo-hl{outline:3px solid #f59e0b !important;outline-offset:3px !important;border-radius:8px}';
  const put = () => {
    if (!document.body || document.getElementById('demo-cap')) return;
    const s = document.createElement('style'); s.textContent = css; document.head.appendChild(s);
    const d = document.createElement('div'); d.id = 'demo-cap'; d.innerHTML = localStorage.getItem('demoCaption') || ''; document.body.appendChild(d);
  };
  document.addEventListener('DOMContentLoaded', put); put();
})();`;

(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true });
  const ctx = await browser.newContext({ viewport: { width: W, height: H }, recordVideo: { dir: path.dirname(OUT), size: { width: W, height: H } } });
  await ctx.addInitScript(OVERLAY);
  const p = await ctx.newPage();
  p.on('dialog', (d) => d.accept());

  const say = async (html, ms = 0) => {
    await p.evaluate((t) => { localStorage.setItem('demoCaption', t); const d = document.getElementById('demo-cap'); if (d) d.innerHTML = t; }, html);
    if (ms) await wait(ms);
  };
  const go = async (url) => { await p.goto(BASE + url); await p.waitForLoadState('networkidle'); };
  const tap = async (loc, nav = true) => {
    loc = loc.first();
    await loc.scrollIntoViewIfNeeded();
    await loc.evaluate((e) => e.classList.add('demo-hl'));
    await wait(650);
    if (nav) await Promise.all([p.waitForNavigation(), loc.click()]); else await loc.click();
    await p.waitForLoadState('networkidle');
  };
  const type = async (sel, text, root = p) => { const l = root.locator(sel).first(); await l.click(); await l.fill(''); await l.pressSequentially(text, { delay: 28 }); };
  const scrollBy = async (px, ms = 1200) => { await p.mouse.move(W / 2, H / 2); await p.mouse.wheel(0, px); await wait(ms); };
  const login = async (user, pass = PASS) => {
    await go('/login');
    await type('input[name=username]', user);
    await type('input[name=password]', pass);
    await tap(p.locator('form button'));
  };
  const logout = async () => { await tap(p.locator('.me-links button')); };

  // ---- title
  await p.setContent(`<html><body style="margin:0;height:100vh;display:grid;place-items:center;background:radial-gradient(120% 80% at 0% 0%,#1d3560,#0f1a2b 60%);font-family:'Segoe UI',sans-serif;color:#fff">
    <div style="text-align:center"><div style="color:#8db8ff;letter-spacing:.2em;font-size:15px;font-weight:600">CSAI 202 · INTRODUCTION TO DATABASE SYSTEMS · TEAM 0001</div>
    <h1 style="font-size:48px;margin:18px 0 10px;letter-spacing:-.02em">Campus Club &amp; Event Management System</h1>
    <div style="font-size:21px;color:#b6c2d4">Application demo · C# (ASP.NET Core) web application on a MySQL database</div>
    <div style="font-size:17px;color:#8597b1;margin-top:26px">Ammar Ahmed · Yasmin Badran · Amany Abdelazeem</div></div></body></html>`);
  await wait(5500);

  // ---- accounts
  await go('/login');
  await say('Four kinds of users: <b>admin</b>, <b>faculty advisor</b>, <b>club leader</b> and <b>student</b>. All data is in 17 tables with 15 triggers and 5 views.', 5500);
  await say('Only the <b>first admin</b> is created by the database script, with a temporary password.');
  await login('admin', 'Admin@2026');
  await say('At the first login he must choose a new password. Passwords are stored as bcrypt hashes, never in the code.', 3500);
  await type('input[name=currentPassword]', 'Admin@2026');
  await type('input[name=newPassword]', 'password');
  await type('input[name=newPassword2]', 'password');
  await tap(p.locator('form.stack button'));
  await say('A weak password (letters only) is refused by the server-side validation.', 3500);
  await type('input[name=currentPassword]', 'Admin@2026');
  await type('input[name=newPassword]', 'Admin@2027x');
  await type('input[name=newPassword2]', 'Admin@2027x');
  await tap(p.locator('form.stack button'));
  await say('Password changed: the admin reaches the administration home page.', 3500);
  await logout();

  await go('/signup');
  await say('Students <b>sign up</b> themselves. Every field is validated in the browser, on the server and in the database.', 2500);
  await type('input[name=firstName]', 'Omar'); await type('input[name=lastName]', 'Khaled');
  await type('input[name=username]', 'mariam.fawzy');
  await type('input[name=email]', 'omar.khaled@example.edu');
  await type('input[name=studentNumber]', '202612345');
  await p.selectOption('select[name=major]', { index: 2 });
  await type('input[name=password]', 'Student2026'); await type('input[name=password2]', 'Student2026');
  await tap(p.locator('form.stack > button'));
  await say('A username that is already taken is reported by name, and the typed values are kept.', 4000);

  // ---- student
  await say('<b>Student</b>: Mariam Fawzy.');
  await login('mariam.fawzy');
  await say('Her home page: activity points, clubs, the events she registered for and events waiting for her rating.', 5000);
  await tap(p.locator('.side nav a', { hasText: 'Browse clubs' }));
  await say('Clubs can be searched by name, filtered by category and sorted by activity level.', 1500);
  await p.selectOption('select[name=category]', 'Technical');
  await p.selectOption('select[name=sort]', { index: 1 });
  await tap(p.locator('form button', { hasText: 'Search' }));
  await wait(2500);
  await tap(p.locator('.side nav a', { hasText: 'Upcoming events' }));
  await say('Upcoming approved events with the seats left. Registration is limited by the capacity (database trigger).', 3000);
  await tap(p.locator('button', { hasText: 'Register' }));
  await wait(3500);
  await tap(p.locator('.side nav a', { hasText: 'Home' }));
  await say('Only students who <b>attended</b> an event can rate it, once.', 1500);
  await tap(p.locator('a[href$="#feedback"]'));
  await p.locator('#feedback').scrollIntoViewIfNeeded();
  await p.selectOption('select[name=rating]', '5');
  await type('textarea[name=comment]', 'Very well organised, thank you.');
  await tap(p.locator('#feedback button'));
  await wait(3000);
  await tap(p.locator('.side nav a', { hasText: 'My activity' }));
  await say('Activity points = 10 per attended event + 5 per feedback + 20 per board role, computed by a view.', 4500);
  await logout();

  // ---- club leader
  await say('<b>Club leader</b>: Lina Sherif, President of the Robotics &amp; AI Club.');
  await login('lina.sherif');
  await go('/leader/1');
  await say('The leader menu appears for every club where the student holds a board role.', 4000);
  await tap(p.locator('.side nav a[href="/leader/1/members"]'));
  await say('The leader accepts or rejects applications and assigns board roles. Only one President per club is allowed.', 2000);
  await tap(p.locator('button', { hasText: 'Accept' }));
  await wait(3000);
  await go('/leader/1/events/new');
  await say('Proposing a new event. Its start must be in the future and its end after the start.', 1000);
  await type('input[name=title]', 'Arduino Basics Workshop');
  await p.selectOption('select[name=category]', 'Workshop');
  await type('textarea[name=description]', 'Hands-on introduction to Arduino for beginners.');
  await p.fill('input[name=start]', '2027-01-20T10:00'); await p.fill('input[name=end]', '2027-01-20T12:00');
  await type('input[name=capacity]', '25'); await type('input[name=expected]', '20');
  await tap(p.locator('form.stack button').last());
  await say('The proposal goes to the faculty advisor. Next the leader requests a venue: busy venues are marked.', 3500);
  const venue = await p.locator('select[name=venueId] option').evaluateAll((os) => (os.find((o) => /Computer Lab 2/.test(o.textContent) && !/BUSY/.test(o.textContent)) || os.find((o) => o.value && !/BUSY/.test(o.textContent))).value);
  await p.locator('select[name=venueId]').scrollIntoViewIfNeeded();
  await p.selectOption('select[name=venueId]', venue);
  await wait(1200);
  await tap(p.locator('button', { hasText: 'Request venue' }));
  await wait(2500);
  await say('An expense request, charged to the club budget of the event\'s fiscal year.', 800);
  await type('input[name=amount]', '600');
  await p.selectOption('form[action$="/expense"] select[name=category]', 'Printing');
  await type('form[action$="/expense"] input[name=description]', 'Kits and handouts');
  await tap(p.locator('button', { hasText: 'Submit expense request' }));
  await wait(3000);
  await logout();

  // ---- faculty advisor
  await say('<b>Faculty advisor</b>: Dr. Ahmed Samir, who supervises three clubs.');
  await login('dr.ahmed.samir');
  await say('His clubs with their pending events and expenses.', 3500);
  await tap(p.locator('.side nav a', { hasText: 'Event approvals' }));
  const card = p.locator('.card', { hasText: 'Arduino Basics Workshop' });
  await card.scrollIntoViewIfNeeded();
  await say('He approves or rejects event proposals of his own clubs only (trigger); a comment is required to reject.', 1500);
  await type('input[name=comment]', 'Approved, good plan.', card);
  await tap(card.locator('button', { hasText: 'Approve' }));
  await wait(3000);
  await tap(p.locator('.side nav a', { hasText: 'Expense approvals' }));
  await say('Expenses: the remaining budget is shown, and a trigger makes sure approved expenses never exceed the allocation.', 1500);
  await type('input[name=justification]', 'Within budget, approved.');
  await tap(p.locator('button', { hasText: 'Approve' }));
  await wait(3500);
  await go('/advisor/clubs/1');
  await p.locator('textarea[name=content]').scrollIntoViewIfNeeded();
  await say('He also sends notes and warnings to the club leaders.', 800);
  await p.selectOption('select[name=noteType]', 'Warning');
  await type('textarea[name=content]', 'Please record attendance within two days of each event.');
  await tap(p.locator('form[action$="/notes"] button'));
  await wait(3000);
  await logout();

  // ---- admin
  await say('<b>Admin</b>: Mona Hassan from the student affairs office.');
  await login('mona.hassan');
  await say('Campus figures, club requests and venue requests waiting for a decision.', 4000);
  await go('/admin/clubs?status=Pending');
  await say('Approving a request to found a new club: the founder becomes its President.', 1500);
  await tap(p.locator('table a').first());
  await tap(p.locator('button', { hasText: 'Approve club' }));
  await wait(2500);
  await say('Assigning a faculty advisor to the new club.', 500);
  await p.selectOption('select[name=advisorId]', { index: 1 });
  await tap(p.locator('form[action$="/advisor"] button'));
  await wait(2500);
  await go('/admin/clubs/1');
  await p.locator('input[name=amount]').scrollIntoViewIfNeeded();
  await say('Budgets: an allocation can never be lowered below what is already approved (trigger).', 800);
  await type('input[name=amount]', '1000');
  await tap(p.locator('form[action="/admin/budgets"] button'));
  await wait(4000);
  await tap(p.locator('.side nav a', { hasText: 'Venue bookings' }));
  await say('Venue requests are checked for time conflicts. The admin confirms, rejects or overrides.', 1500);
  const row = p.locator('tr', { hasText: 'Arduino Basics Workshop' });
  await tap(row.locator('button', { hasText: /Confirm|Override/ }));
  await wait(3500);
  await tap(p.locator('.side nav a', { hasText: 'Reports' }));
  await say('Managerial and statistical reports, computed live from the views and printable.', 1500);
  for (let i = 0; i < 6; i++) await scrollBy(520, 1500);
  await logout();

  // ---- end
  await say('');
  await p.setContent(`<html><body style="margin:0;height:100vh;display:grid;place-items:center;background:radial-gradient(120% 80% at 0% 0%,#1d3560,#0f1a2b 60%);font-family:'Segoe UI',sans-serif;color:#fff">
    <div style="text-align:center"><h1 style="font-size:44px;margin:0 0 12px">Thank you</h1><div style="font-size:20px;color:#b6c2d4">Campus Club &amp; Event Management System · CSAI 202 · Team 0001</div></div></body></html>`);
  await wait(4000);

  const video = p.video();
  await ctx.close();
  await browser.close();
  fs.renameSync(await video.path(), OUT);
  console.log('saved', OUT);
})().catch((e) => { console.error(e); process.exit(1); });
