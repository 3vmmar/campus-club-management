/*
 * End-to-end smoke test: logs in as every user type, opens every page and
 * runs the main workflows through HTTP, the same way a browser does.
 * Usage:  node tools/smoke_test.js http://localhost:3000
 * Run it on a FRESH database (it creates and changes data).
 */
const BASE = process.argv[2] || 'http://localhost:3000';
const PASS = 'Club@2026';
let failures = 0; let checks = 0;

class Client {
  constructor() { this.cookie = ''; }
  async req(method, path, form, depth = 0) {
    const opts = { method, redirect: 'manual', headers: { cookie: this.cookie } };
    if (form) { opts.body = new URLSearchParams(form).toString(); opts.headers['content-type'] = 'application/x-www-form-urlencoded'; }
    const res = await fetch(BASE + path, opts);
    const sc = res.headers.get('set-cookie');
    if (sc) this.cookie = sc.split(';')[0];
    const text = await res.text();
    if (process.env.TRACE) console.log('   ', method, path, res.status, res.headers.get('location') || '');
    if (res.status === 302) {
      const loc = res.headers.get('location');
      if (depth > 8) throw new Error('Redirect loop at ' + loc);
      return this.req('GET', loc.startsWith('http') ? new URL(loc).pathname + new URL(loc).search : loc, undefined, depth + 1);
    }
    return { status: res.status, text, path };
  }
  get(p) { return this.req('GET', p); }
  post(p, f) { return this.req('POST', p, f || {}); }
}

function check(label, cond, extra = '') {
  checks++;
  if (cond) console.log(`  ok   ${label}`);
  else { failures++; console.log(`  FAIL ${label} ${extra}`); }
}
const flashOf = (html) => [...html.matchAll(/<div class="flash (ok|error)">([^<]*)<\/div>/g)].map((m) => `${m[1]}: ${m[2]}`).join(' | ');
async function page(c, path, mustContain) {
  const r = await c.get(path);
  check(`GET ${path}`, r.status === 200 && !r.text.includes('Something went wrong') && (!mustContain || r.text.includes(mustContain)), `(status ${r.status})`);
  return r;
}
async function login(user, pass = PASS) {
  const c = new Client();
  await c.get('/login');
  const r = await c.post('/login', { username: user, password: pass });
  check(`login ${user}`, !r.path.startsWith('/login'), flashOf(r.text));
  return c;
}
const idFrom = (html, re) => { const m = html.match(re); return m ? Number(m[1]) : null; };
const future = (days, hour) => { const d = new Date(Date.now() + days * 86400000); d.setHours(hour, 0, 0, 0); const p = (n) => String(n).padStart(2, '0'); return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(hour)}:00`; };

(async () => {
  console.log('== Bootstrap admin: forced password change');
  let a0 = new Client(); await a0.get('/login');
  let r = await a0.post('/login', { username: 'admin', password: 'Admin@2026' });
  check('bootstrap admin is sent to change password', r.path === '/account/password');
  r = await a0.get('/admin');
  check('other pages blocked until password changed', r.path === '/account/password');
  r = await a0.post('/account/password', { currentPassword: 'Admin@2026', newPassword: 'NewAdmin2026', newPassword2: 'NewAdmin2026' });
  check('password changed', flashOf(r.text).includes('password was changed'), flashOf(r.text));
  r = await a0.post('/logout'); a0 = await login('admin', 'NewAdmin2026');

  console.log('== Wrong password and unauthorised access');
  const anon = new Client();
  r = await anon.post('/login', { username: 'mona.hassan', password: 'wrong' });
  check('wrong password rejected', flashOf(r.text).includes('Wrong username or password'));
  r = await anon.get('/admin');
  check('anonymous redirected to login', r.path === '/login');

  console.log('== Student sign-up');
  const s0 = new Client();
  r = await s0.post('/signup', { firstName: 'Test', lastName: 'Student', username: 'test.student', email: 'test.student@example.edu', studentNumber: '202609999', major: 'Physics of Universe', academicYear: '1', password: 'short', password2: 'short' });
  check('weak password rejected', flashOf(r.text).includes('Password must be at least 8'));
  r = await s0.post('/signup', { firstName: 'Test', lastName: 'Student', username: 'test.student', email: 'test.student@example.edu', studentNumber: '202609999', major: 'Physics of Universe', academicYear: '1', password: 'Student2026', password2: 'Student2026' });
  check('sign-up works', flashOf(r.text).includes('account was created'), flashOf(r.text));
  r = await s0.post('/signup', { firstName: 'Test', lastName: 'Again', username: 'test.student', email: 'x@example.edu', studentNumber: '202609998', major: 'Physics of Universe', academicYear: '1', password: 'Student2026', password2: 'Student2026' });
  check('duplicate username rejected', flashOf(r.text).includes('username is already taken'), flashOf(r.text));
  const newStudent = await login('test.student', 'Student2026');

  console.log('== Admin pages');
  const admin = await login('mona.hassan');
  for (const p of ['/admin', '/admin/clubs', '/admin/clubs?status=Pending', '/admin/clubs/1', '/admin/clubs/14', '/admin/budgets', '/admin/venues', '/admin/venues/new', '/admin/venues/1/edit',
    '/admin/bookings', '/admin/users', '/admin/users?type=Advisor', '/admin/users/new?type=Admin', '/admin/users/new?type=Advisor', '/admin/announcements', '/admin/reports', '/announcements', '/account', '/account/password', '/events/1']) await page(admin, p);
  r = await admin.get('/student');
  check('admin cannot open student pages', r.status === 403);

  console.log('== Admin workflows');
  r = await admin.post('/admin/users/new', { type: 'Advisor', firstName: 'Rania', lastName: 'Fahmy', username: 'dr.rania.fahmy', email: 'dr.rania.fahmy@example.edu', staffNumber: 'FAC-2001', title: 'Assistant Professor', department: 'Arts', password: 'Temp2026x' });
  check('create advisor', flashOf(r.text).includes('was created'), flashOf(r.text));
  r = await admin.post('/admin/users/new', { type: 'Admin', firstName: 'Hany', lastName: 'Saber', username: 'hany.saber', email: 'hany.saber@example.edu', position: 'Officer', password: 'Temp2026x' });
  check('admin creates admin', flashOf(r.text).includes('was created'), flashOf(r.text));
  const newAdv = await (async () => { const c = new Client(); await c.post('/login', { username: 'dr.rania.fahmy', password: 'Temp2026x' }); return c; })();
  r = await newAdv.get('/advisor'); check('new advisor must change password first', r.path === '/account/password');
  r = await admin.post('/admin/clubs/14/decide', { decision: 'approve' });
  check('approve club request', flashOf(r.text).includes('The club is active'), flashOf(r.text));
  r = await admin.post('/admin/clubs/16/decide', { decision: 'approve' });
  check('cannot decide twice', flashOf(r.text).includes('already decided'), flashOf(r.text));
  r = await admin.get('/admin/users?type=Advisor');
  const advId = idFrom(r.text, /action="\/admin\/users\/(\d+)\/status"[\s\S]{0,300}?<\/form>[\s\S]{0,40}<\/td>\s*<\/tr>/);
  r = await admin.post('/admin/clubs/14/advisor', { advisorId: '5' });
  check('assign advisor', flashOf(r.text).includes('advisor was assigned'), flashOf(r.text));
  r = await admin.post('/admin/budgets', { clubId: '14', fy: '2026', amount: '7000', notes: 'First allocation' });
  check('allocate budget', flashOf(r.text).includes('budget was saved'), flashOf(r.text));
  r = await admin.post('/admin/budgets', { clubId: '1', fy: '2026', amount: '10', notes: 'too low' });
  check('budget cannot drop below approved spending (trigger)', flashOf(r.text).includes('cannot be lower'), flashOf(r.text));
  r = await admin.post('/admin/budgets', { clubId: '1', fy: '2026', amount: 'abc' });
  check('invalid amount rejected', flashOf(r.text).includes('must be an amount'), flashOf(r.text));
  r = await admin.post('/admin/venues/new', { name: 'Innovation Studio', venueType: 'Lab', building: 'Library', roomNumber: 'L-3', capacity: '45', facilities: 'Projector', otherFacilities: '3D Printer, Laser Cutter' });
  check('add venue with facilities', flashOf(r.text).includes('venue was added'), flashOf(r.text));
  r = await admin.post('/admin/announcements', { audience: 'AllStudents', title: 'Smoke test notice', body: 'Published by the automated test.' });
  check('publish announcement', flashOf(r.text).includes('was published'), flashOf(r.text));
  r = await admin.post('/admin/users/4/status', { status: 'Inactive' });
  check('deactivate account', flashOf(r.text).includes('now inactive'), flashOf(r.text));
  r = await new Client().post('/login', { username: 'dr.ahmed.samir', password: PASS });
  check('deactivated user cannot log in', flashOf(r.text).includes('deactivated'), flashOf(r.text));
  r = await admin.post('/admin/users/4/status', { status: 'Active' });
  check('reactivate account', flashOf(r.text).includes('now active'), flashOf(r.text));

  console.log('== Club leader');
  const leader = await login('lina.sherif');
  r = await leader.get('/student');
  const clubId = r.text.includes('href="/leader/1"') ? 1 : null; // Robotics & AI Club, where she is President
  check('leader menu shown', !!clubId);
  const L = `/leader/${clubId}`;
  for (const p of [L, `${L}/members`, `${L}/events`, `${L}/events/new`, `${L}/expenses`, `${L}/announcements`, `${L}/reports`, `${L}/profile`]) await page(leader, p);
  r = await leader.get('/leader/2'); check('leader cannot manage another club', r.status === 403 || clubId === 2);
  r = await leader.post(`${L}/events/new`, { title: 'Smoke Test Workshop', category: 'Workshop', description: 'Created by the test.', start: future(10, 14), end: future(10, 16), capacity: '20', expected: '15' });
  check('propose event', flashOf(r.text).includes('proposal was sent'), flashOf(r.text));
  const evId = idFrom(r.path, /events\/(\d+)/);
  r = await leader.post(`${L}/events/new`, { title: 'Bad', category: 'Workshop', start: future(10, 16), end: future(10, 14), capacity: '0' });
  check('invalid event rejected', flashOf(r.text).includes('end after it starts'), flashOf(r.text));
  r = await leader.get(`${L}/events/${evId}`);
  const venueOpt = idFrom(r.text, /<option value="(\d+)">Classroom S-101/) || idFrom(r.text, /<option value="(\d+)">[^<]*seats(?![^<]*BUSY)/);
  r = await leader.post(`${L}/events/${evId}/book`, { venueId: String(venueOpt), start: future(10, 13), end: future(10, 17) });
  check('request venue', flashOf(r.text).includes('Venue requested'), flashOf(r.text));
  r = await leader.post(`${L}/events/${evId}/expense`, { amount: '600', category: 'Printing', description: 'Handouts for participants' });
  check('submit expense', flashOf(r.text).includes('expense request was sent'), flashOf(r.text));
  r = await leader.post(`${L}/announcements`, { title: 'Smoke test meeting', body: 'Meeting on Thursday.' });
  check('club announcement', flashOf(r.text).includes('published to all club members'), flashOf(r.text));
  r = await leader.post(`${L}/profile`, { description: 'Updated by the automated test to check the profile form.', category: 'Technical', meetingSchedule: 'Mondays 17:00', contactEmail: 'club@example.edu' });
  check('update club profile', flashOf(r.text).includes('profile was updated'), flashOf(r.text));
  r = await leader.get(`${L}/members`);
  const pendingSid = idFrom(r.text, /members\/(\d+)\/decide/);
  if (pendingSid) { r = await leader.post(`${L}/members/${pendingSid}/decide`, { decision: 'accept' }); check('accept application', flashOf(r.text).includes('now a member'), flashOf(r.text)); }
  r = await leader.get(`${L}/members`);
  const memberSid = r.text.split('<tr>').filter((row) => row.includes('value="Member" selected')).map((row) => idFrom(row, /members\/(\d+)\/role/)).find(Boolean);
  r = await leader.post(`${L}/members/${memberSid}/role`, { role: 'President' });
  check('second President blocked (unique index)', flashOf(r.text).includes('already has an active President'), flashOf(r.text));
  r = await leader.post(`${L}/members/${memberSid}/role`, { role: 'Secretary' });
  check('assign board role', flashOf(r.text).includes('role was updated'), flashOf(r.text));
  r = await leader.post(`${L}/members/37/role`, { role: 'Secretary' });
  check('President cannot step down without a successor', flashOf(r.text).includes('Assign another President'), flashOf(r.text));

  console.log('== Faculty advisor');
  const adv = await login('dr.ahmed.samir');
  for (const p of ['/advisor', '/advisor/events', '/advisor/expenses', '/advisor/reports', '/advisor/clubs/1', '/announcements']) await page(adv, p);
  r = await adv.get('/advisor/clubs/2'); check('advisor blocked from a club they do not supervise', r.status === 403);
  r = await adv.post(`/advisor/events/${evId}/decide`, { decision: 'reject', comment: '' });
  check('reject needs a comment', flashOf(r.text).includes('Comment is required'), flashOf(r.text));
  r = await adv.post(`/advisor/events/${evId}/decide`, { decision: 'approve', comment: 'Looks good.' });
  check('approve event', flashOf(r.text).includes('approved'), flashOf(r.text));
  r = await adv.get('/advisor/expenses');
  const expId = idFrom(r.text, /expenses\/(\d+)\/decide/);
  r = await adv.post(`/advisor/expenses/${expId}/decide`, { decision: 'approve', justification: 'Reasonable.' });
  check('approve expense', flashOf(r.text).includes('approved'), flashOf(r.text));
  r = await adv.post('/advisor/clubs/1/notes', { noteType: 'Remark', content: 'Remark written by the automated test.' });
  check('write advisor note', flashOf(r.text).includes('note was saved'), flashOf(r.text));
  r = await adv.post('/advisor/clubs/2/notes', { noteType: 'Note', content: 'Should not be allowed.' });
  check('note for another club blocked (trigger)', flashOf(r.text).includes('Only the current advisor'), flashOf(r.text));

  console.log('== Admin confirms the booking');
  r = await admin.get('/admin/bookings');
  const bookingId = idFrom(r.text, new RegExp(`bookings/(\\d+)/decide[\\s\\S]{0,50}`)) ;
  const all = [...r.text.matchAll(/events\/(\d+)">[^<]*<\/a>[\s\S]*?bookings\/(\d+)\/decide/g)].map((m) => [Number(m[1]), Number(m[2])]);
  const mine = (all.find(([e]) => e === evId) || [])[1] || bookingId;
  r = await admin.post(`/admin/bookings/${mine}/decide`, { decision: 'reject' });
  check('reject without reason blocked', flashOf(r.text).includes('give a reason'), flashOf(r.text));
  r = await admin.post(`/admin/bookings/${mine}/decide`, { decision: 'confirm', note: 'OK' });
  check('confirm booking', flashOf(r.text).includes('booking was confirmed') || flashOf(r.text).includes('Venue time conflict'), flashOf(r.text));

  console.log('== Student');
  const st = await login('mariam.fawzy');
  for (const p of ['/student', '/clubs', '/clubs?q=chess&sort=activity', '/clubs/1', '/clubs/request', '/events', '/events?category=Workshop', '/me/activity', '/announcements', '/account']) await page(st, p);
  r = await st.get('/leader/1'); check('student without board role cannot open leader pages', r.status === 403);
  r = await st.post(`/events/${evId}/register`);
  check('register for event', flashOf(r.text).includes('You are registered'), flashOf(r.text));
  r = await st.post(`/events/${evId}/register`);
  check('double registration blocked', flashOf(r.text).includes('already registered'), flashOf(r.text));
  r = await st.post(`/events/${evId}/cancel`);
  check('cancel registration', flashOf(r.text).includes('cancelled'), flashOf(r.text));
  r = await st.post(`/events/${evId}/register`);
  check('register again', flashOf(r.text).includes('You are registered'), flashOf(r.text));
  r = await newStudent.get('/events');
  const fullId = idFrom(r.text, /events\/(\d+)">[^<]*<\/a>[\s\S]{0,400}?>Full</);
  if (fullId) { r = await newStudent.post(`/events/${fullId}/register`); check('full event blocked (capacity trigger)', flashOf(r.text).includes('capacity has been reached'), flashOf(r.text)); }
  r = await st.get('/student');
  const rateId = idFrom(r.text, /events\/(\d+)#feedback/);
  if (rateId) { r = await st.post(`/events/${rateId}/feedback`, { rating: '4', comment: 'Test feedback' }); check('give feedback on attended event', flashOf(r.text).includes('Thank you'), flashOf(r.text)); }
  r = await newStudent.post('/events/1/feedback', { rating: '5' });
  check('feedback from non-attendee blocked (trigger)', flashOf(r.text).includes('Only students who attended'), flashOf(r.text));
  r = await st.post('/clubs/request', { name: 'Smoke Test Society', category: 'Other', description: 'A club created by the automated test run.', meetingSchedule: '', contactEmail: '' });
  check('request a new club', flashOf(r.text).includes('request was sent'), flashOf(r.text));
  r = await newStudent.post('/clubs/2/apply');
  check('apply to club', flashOf(r.text).includes('Application sent'), flashOf(r.text));
  r = await newStudent.post('/clubs/2/withdraw');
  check('withdraw application', flashOf(r.text).includes('withdrew'), flashOf(r.text));
  r = await st.post('/announcements/read-all');
  check('mark all announcements read', flashOf(r.text).includes('marked as read'), flashOf(r.text));

  console.log('== Leader cancels the event (notifies registrants)');
  r = await leader.post(`${L}/events/${evId}/cancel`, { reason: 'Test cancellation' });
  check('cancel event', flashOf(r.text).includes('was cancelled'), flashOf(r.text));
  r = await st.get('/announcements');
  check('registrant received the cancellation notice', r.text.includes('Cancelled: Smoke Test Workshop'));

  console.log(`\n${checks - failures}/${checks} checks passed`);
  process.exit(failures ? 1 : 0);
})().catch((e) => { console.error(e); process.exit(2); });
