// Club Leader functionality (a student with an active board role in the club).
const express = require('express');
const db = require('../db');
const C = require('../constants');
const { wrap, flash, attempt, requireLogin, requireRole, requireLeader, Check, fail, fiscalYearOf, fmt } = require('../util');

const router = express.Router({ mergeParams: true });
router.use(requireLogin, requireRole('Student'), requireLeader);

const base = (req) => `/leader/${req.club.ClubID}`;

async function loadEvent(req, res) {
  const ev = await db.one('eventDetail', [Number(req.params.eventId)]);
  if (!ev || ev.ClubID !== req.club.ClubID) {
    res.status(404).render('error', { title: 'Event not found', message: 'This event does not belong to your club.' });
    return null;
  }
  return ev;
}

// ---------- dashboard & statistics ----------
router.get('/', wrap(async (req, res) => {
  const id = req.club.ClubID;
  const [stats, budgets, notes, events] = await Promise.all([
    db.one('clubStats', [id, id, id, id, id]), db.q('clubBudgets', [id]), db.q('clubNotes', [id]), db.q('clubEvents', [id])]);
  const upcoming = events.filter((e) => ['Approved', 'Proposed'].includes(e.Status) && new Date(e.EndDateTime.replace(' ', 'T')) >= new Date()).reverse();
  const needAttendance = events.filter((e) => e.Status === 'Approved' && new Date(e.EndDateTime.replace(' ', 'T')) < new Date());
  res.render('leader/dashboard', { title: req.club.Name, stats, budget: budgets[0], notes, upcoming, needAttendance });
}));

router.get('/reports', wrap(async (req, res) => {
  const id = req.club.ClubID;
  const [growth, events, ratings, budgets, stats] = await Promise.all([
    db.q('clubMemberGrowth', [id]), db.q('clubEvents', [id]), db.q('clubRatingDistribution', [id]), db.q('clubBudgets', [id]),
    db.one('clubStats', [id, id, id, id, id])]);
  let total = 0;
  const cumulative = growth.map((g) => ({ ...g, Total: (total += Number(g.NewMembers)) }));
  res.render('leader/reports', { title: 'Club statistics', growth: cumulative, events: events.filter((e) => e.Status === 'Completed'), ratings, budgets, stats });
}));

// ---------- profile ----------
router.get('/profile', wrap(async (req, res) => {
  const club = await db.one('clubDetail', [req.club.ClubID]);
  res.render('leader/profile', { title: 'Club profile', clubInfo: club });
}));

router.post('/profile', wrap(async (req, res) => {
  const c = new Check(req.body).str('description', 'Description', { min: 20, max: 1000 }).oneOf('category', 'Category', C.clubCategories)
    .str('meetingSchedule', 'Meeting schedule', { required: false, max: 100 }).email('contactEmail', 'Contact e-mail', { required: false });
  if (!c.ok()) return fail(req, res, `${base(req)}/profile`, c);
  const v = c.values;
  return attempt(req, res, `${base(req)}/profile`, () => db.q('clubUpdateProfile', [v.description, v.category, v.meetingSchedule, v.contactEmail, req.club.ClubID]),
    'The club profile was updated.');
}));

// ---------- members ----------
router.get('/members', wrap(async (req, res) => {
  const members = await db.q('clubMembers', [req.club.ClubID]);
  res.render('leader/members', { title: 'Members', pending: members.filter((m) => m.Status === 'Pending'), active: members.filter((m) => m.Status === 'Active') });
}));

router.post('/members/:studentId/decide', wrap(async (req, res) => {
  const decision = req.body.decision === 'accept' ? 'Active' : 'Rejected';
  return attempt(req, res, `${base(req)}/members`, () => db.q('membershipDecide', [decision, decision, req.club.ClubID, Number(req.params.studentId)]),
    decision === 'Active' ? 'The student is now a member.' : 'The application was rejected.');
}));

router.post('/members/:studentId/role', wrap(async (req, res) => {
  const c = new Check(req.body).oneOf('role', 'Role', C.boardRoles);
  if (!c.ok()) return fail(req, res, `${base(req)}/members`, c);
  const sid = Number(req.params.studentId);
  if (sid === req.session.user.id && c.values.role !== 'President' && req.club.Role === 'President') {
    flash(req, 'error', 'Assign another President before giving up your own role.');
    return res.redirect(`${base(req)}/members`);
  }
  return attempt(req, res, `${base(req)}/members`, () => db.q('membershipSetRole', [c.values.role, req.club.ClubID, sid]), 'The role was updated.');
}));

router.post('/members/:studentId/remove', wrap(async (req, res) => {
  const sid = Number(req.params.studentId);
  if (sid === req.session.user.id) { flash(req, 'error', 'You cannot remove yourself. Use "Withdraw" on the club page instead.'); return res.redirect(`${base(req)}/members`); }
  return attempt(req, res, `${base(req)}/members`, () => db.q('membershipRemove', [req.club.ClubID, sid]), 'The member was removed.');
}));

// ---------- events ----------
router.get('/events', wrap(async (req, res) => {
  const events = await db.q('clubEvents', [req.club.ClubID]);
  res.render('leader/events', { title: 'Events', events });
}));

function eventCheck(body) {
  const c = new Check(body).str('title', 'Title', { min: 3, max: 150 }).str('description', 'Description', { required: false, max: 2000 })
    .oneOf('category', 'Category', C.eventCategories).datetime('start', 'Start', { future: true }).datetime('end', 'End')
    .int('capacity', 'Capacity', { min: 1, max: 5000 }).int('expected', 'Expected attendance', { required: false, min: 0, max: 5000 });
  if (c.values.start && c.values.end && c.values.end <= c.values.start) c.errors.push('The event must end after it starts.');
  if (c.values.expected && c.values.capacity && c.values.expected > c.values.capacity) c.errors.push('Expected attendance cannot exceed the capacity.');
  return c;
}

router.get('/events/new', (req, res) => res.render('leader/event_form', { title: 'Propose an event', ev: null }));

router.post('/events/new', wrap(async (req, res) => {
  const c = eventCheck(req.body);
  if (!c.ok()) return fail(req, res, `${base(req)}/events/new`, c);
  const v = c.values;
  let newId = null;
  try {
    const r = await db.q('eventInsert', [req.club.ClubID, req.session.user.id, v.title, v.description, v.category, v.start, v.end, v.expected, v.capacity]);
    newId = r.insertId;
  } catch (err) {
    const msg = db.friendlyError(err); if (!msg) throw err;
    flash(req, 'error', msg); req.session.formData = req.body; return res.redirect(`${base(req)}/events/new`);
  }
  flash(req, 'ok', 'The proposal was sent to your faculty advisor. Next, request a venue for it.');
  return res.redirect(`${base(req)}/events/${newId}`);
}));

router.get('/events/:eventId', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const s = ev.StartDateTime; const e = ev.EndDateTime;
  const [bookings, registrants, expenses, venues, budget] = await Promise.all([
    db.q('eventBookings', [ev.EventID]), db.q('eventRegistrants', [ev.EventID]), db.q('eventExpenses', [ev.EventID]),
    db.q('venuesForEvent', [e, s, ev.Capacity]), db.one('budgetExists', [ev.ClubID, fiscalYearOf(ev.StartDateTime)])]);
  const now = new Date();
  res.render('leader/event', { title: ev.Title, ev, bookings, registrants, expenses, venues, budget,
    fiscalYear: fiscalYearOf(ev.StartDateTime),
    started: new Date(ev.StartDateTime.replace(' ', 'T')) <= now, ended: new Date(ev.EndDateTime.replace(' ', 'T')) <= now,
    hasLiveBooking: bookings.some((b) => ['Requested', 'Confirmed'].includes(b.Status)) });
}));

router.get('/events/:eventId/edit', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  if (ev.Status !== 'Proposed') { flash(req, 'error', 'Only proposals can be edited. Use "Reschedule" for approved events.'); return res.redirect(`${base(req)}/events/${ev.EventID}`); }
  res.render('leader/event_form', { title: 'Edit proposal', ev });
}));

router.post('/events/:eventId/edit', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const c = eventCheck(req.body);
  if (!c.ok()) return fail(req, res, `${base(req)}/events/${ev.EventID}/edit`, c);
  const v = c.values;
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, async () => {
    const r = await db.q('eventUpdateProposal', [v.title, v.description, v.category, v.start, v.end, v.expected, v.capacity, ev.EventID, req.club.ClubID]);
    if (!r.affectedRows) throw Object.assign(new Error('not editable'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This event can no longer be edited.' });
  }, 'The proposal was updated.');
}));

router.post('/events/:eventId/reschedule', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const c = new Check(req.body).datetime('start', 'New start', { future: true }).datetime('end', 'New end');
  if (c.values.start && c.values.end && c.values.end <= c.values.start) c.errors.push('The event must end after it starts.');
  if (!c.ok()) return fail(req, res, `${base(req)}/events/${ev.EventID}`, c);
  const v = c.values;
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.tx(async (conn) => {
    const r = await db.q('eventReschedule', [v.start, v.end, ev.EventID, req.club.ClubID], conn);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'Only approved events can be rescheduled.' });
    await db.q('bookingsCancelForEvent', ['Event rescheduled by the club.', ev.EventID], conn);
    await db.q('announcementInsert', [req.session.user.id, null, ev.EventID, `Rescheduled: ${ev.Title}`,
      `"${ev.Title}" has been moved to ${fmt.dateTime(v.start)}. The new date needs advisor approval; your registration stays valid.${req.body.reason ? ' Reason: ' + String(req.body.reason).slice(0, 300) : ''}`,
      'EventRegistrants'], conn);
  }), 'The event was rescheduled and registered students were notified. It needs advisor approval and a new venue booking.');
}));

router.post('/events/:eventId/cancel', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const reason = String(req.body.reason || '').trim().slice(0, 300);
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.tx(async (conn) => {
    const r = await db.q('eventCancel', [ev.EventID, req.club.ClubID], conn);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This event cannot be cancelled.' });
    await db.q('bookingsCancelForEvent', ['Event cancelled by the club.', ev.EventID], conn);
    if (ev.RegisteredCount > 0) {
      await db.q('announcementInsert', [req.session.user.id, null, ev.EventID, `Cancelled: ${ev.Title}`,
        `Unfortunately "${ev.Title}" planned for ${fmt.dateTime(ev.StartDateTime)} has been cancelled.${reason ? ' Reason: ' + reason : ''}`, 'EventRegistrants'], conn);
    }
  }), 'The event was cancelled, its venue booking released and registered students notified.');
}));

router.post('/events/:eventId/complete', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const r = await db.q('eventComplete', [ev.EventID, req.club.ClubID]);
  flash(req, r.affectedRows ? 'ok' : 'error', r.affectedRows ? 'The event is marked as completed.' : 'Only approved events that have ended can be completed.');
  res.redirect(`${base(req)}/events/${ev.EventID}`);
}));

router.post('/events/:eventId/book', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const c = new Check(req.body).int('venueId', 'Venue', { min: 1 }).datetime('start', 'Booking start').datetime('end', 'Booking end');
  if (c.values.start && c.values.end && c.values.end <= c.values.start) c.errors.push('The booking must end after it starts.');
  if (!['Proposed', 'Approved'].includes(ev.Status)) c.errors.push('Venues can only be requested for proposed or approved events.');
  if (!c.ok()) return fail(req, res, `${base(req)}/events/${ev.EventID}`, c);
  const v = c.values;
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.q('bookingInsert', [ev.EventID, v.venueId, req.session.user.id, v.start, v.end]),
    'Venue requested. The student affairs office will confirm it.');
}));

router.post('/events/:eventId/attendance', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  if (new Date(ev.StartDateTime.replace(' ', 'T')) > new Date()) { flash(req, 'error', 'Attendance can be recorded once the event has started.'); return res.redirect(`${base(req)}/events/${ev.EventID}`); }
  const entries = Object.entries(req.body).filter(([k, v]) => /^att_\d+$/.test(k) && ['Attended', 'Absent', 'Pending'].includes(v));
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.tx(async (conn) => {
    for (const [k, v] of entries) await db.q('attendanceSet', [v, ev.EventID, Number(k.slice(4))], conn);
  }), `Attendance saved for ${entries.length} students.`);
}));

router.post('/events/:eventId/expense', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const c = new Check(req.body).money('amount', 'Amount', { min: 1, max: 1000000 }).oneOf('category', 'Category', C.expenseCategories)
    .str('description', 'Description', { min: 5, max: 500 });
  if (!['Proposed', 'Approved', 'Completed'].includes(ev.Status)) c.errors.push('Expenses can only be requested for active or completed events.');
  if (!c.ok()) return fail(req, res, `${base(req)}/events/${ev.EventID}`, c);
  const fy = fiscalYearOf(ev.StartDateTime);
  if (!(await db.one('budgetExists', [ev.ClubID, fy]))) { flash(req, 'error', `Your club has no budget for fiscal year ${fy}/${fy + 1}. Ask the administration to allocate one.`); return res.redirect(`${base(req)}/events/${ev.EventID}`); }
  const v = c.values;
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.q('expenseInsert', [ev.EventID, ev.ClubID, fy, req.session.user.id, v.amount, v.category, v.description]),
    'The expense request was sent to your faculty advisor.');
}));

router.post('/events/:eventId/notify', wrap(async (req, res) => {
  const ev = await loadEvent(req, res); if (!ev) return;
  const c = new Check(req.body).str('title', 'Title', { min: 3, max: 150 }).str('body', 'Message', { min: 5, max: 4000 });
  if (!c.ok()) return fail(req, res, `${base(req)}/events/${ev.EventID}`, c);
  return attempt(req, res, `${base(req)}/events/${ev.EventID}`, () => db.q('announcementInsert', [req.session.user.id, null, ev.EventID, c.values.title, c.values.body, 'EventRegistrants']),
    'The message was sent to the registered students.');
}));

// ---------- money ----------
router.get('/expenses', wrap(async (req, res) => {
  const [expenses, budgets] = await Promise.all([db.q('clubExpenses', [req.club.ClubID]), db.q('clubBudgets', [req.club.ClubID])]);
  res.render('leader/expenses', { title: 'Budget & expenses', expenses, budgets });
}));

// ---------- announcements ----------
router.get('/announcements', wrap(async (req, res) => {
  const list = await db.q('clubAnnouncements', [req.club.ClubID, req.club.ClubID]);
  res.render('leader/announcements', { title: 'Club announcements', list });
}));

router.post('/announcements', wrap(async (req, res) => {
  const c = new Check(req.body).str('title', 'Title', { min: 3, max: 150 }).str('body', 'Message', { min: 5, max: 4000 });
  if (!c.ok()) return fail(req, res, `${base(req)}/announcements`, c);
  return attempt(req, res, `${base(req)}/announcements`, () => db.q('announcementInsert', [req.session.user.id, req.club.ClubID, null, c.values.title, c.values.body, 'ClubMembers']),
    'The announcement was published to all club members.');
}));

module.exports = router;
