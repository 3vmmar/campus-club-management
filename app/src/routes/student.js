// Student functionality: clubs, events, feedback, participation, announcements.
const express = require('express');
const db = require('../db');
const C = require('../constants');
const { wrap, flash, attempt, requireLogin, requireRole, Check, fail } = require('../util');

const router = express.Router();
const student = [requireLogin, requireRole('Student')];

// ---------- dashboard ----------
router.get('/student', student, wrap(async (req, res) => {
  const id = req.session.user.id;
  const [points, upcoming, toRate, clubs, anns] = await Promise.all([
    db.one('myActivityPoints', [id]), db.q('myUpcoming', [id]), db.q('pendingFeedback', [id]),
    db.q('myMemberships', [id]), db.q('studentAnnouncements', [id, id, id, id]),
  ]);
  res.render('student/dashboard', { title: 'Home', points, upcoming, toRate,
    clubs: clubs.filter((c) => c.Status === 'Active'), pendingApps: clubs.filter((c) => c.Status === 'Pending'),
    unread: anns.filter((a) => !a.ReadAt).slice(0, 4), unreadCount: anns.filter((a) => !a.ReadAt).length });
}));

// ---------- clubs ----------
router.get('/clubs', student, wrap(async (req, res) => {
  const f = { q: String(req.query.q || '').trim(), category: C.clubCategories.includes(req.query.category) ? req.query.category : '',
    sort: ['activity', 'members', 'name'].includes(req.query.sort) ? req.query.sort : 'name' };
  const clubs = await db.q('browseClubs', [req.session.user.id, f.q, f.q, f.q, f.category, f.category, f.sort, f.sort]);
  res.render('student/clubs', { title: 'Browse clubs', clubs, f });
}));

router.get('/clubs/request', student, wrap(async (req, res) => {
  const requests = await db.q('myClubRequests', [req.session.user.id]);
  res.render('student/club_request', { title: 'Request a new club', requests });
}));

router.post('/clubs/request', student, wrap(async (req, res) => {
  const c = new Check(req.body).str('name', 'Club name', { min: 3, max: 100 }).oneOf('category', 'Category', C.clubCategories)
    .str('description', 'Description', { min: 20, max: 1000 }).str('meetingSchedule', 'Meeting schedule', { required: false, max: 100 })
    .email('contactEmail', 'Contact e-mail', { required: false });
  if (!c.ok()) return fail(req, res, '/clubs/request', c);
  const v = c.values;
  return attempt(req, res, '/clubs/request', () => db.q('clubRequestInsert',
    [v.name, v.category, v.description, v.meetingSchedule, v.contactEmail, req.session.user.id]),
  'Your request was sent to the student affairs office. You will become the President when it is approved.');
}));

router.get('/clubs/:id', student, wrap(async (req, res) => {
  const id = Number(req.params.id);
  const club = await db.one('clubDetail', [id]);
  if (!club || !['Active', 'Suspended'].includes(club.Status)) return res.status(404).render('error', { title: 'Club not found', message: 'This club does not exist or is not active.' });
  const [board, events, membership] = await Promise.all([
    db.q('clubBoard', [id]), db.q('clubUpcomingEvents', [id]), db.one('myMembership', [req.session.user.id, id])]);
  res.render('student/club', { title: club.Name, club, board, events, membership });
}));

router.post('/clubs/:id/apply', student, wrap(async (req, res) => {
  const id = Number(req.params.id); const me = req.session.user.id;
  const club = await db.one('clubDetail', [id]);
  if (!club || club.Status !== 'Active') { flash(req, 'error', 'This club is not accepting members.'); return res.redirect(`/clubs/${id}`); }
  const m = await db.one('myMembership', [me, id]);
  if (m && ['Active', 'Pending'].includes(m.Status)) { flash(req, 'error', 'You already applied to or belong to this club.'); return res.redirect(`/clubs/${id}`); }
  return attempt(req, res, `/clubs/${id}`, () => (m ? db.q('membershipReapply', [me, id]) : db.q('membershipApply', [me, id])),
    'Application sent. A club leader will review it.');
}));

router.post('/clubs/:id/withdraw', student, wrap(async (req, res) => {
  const id = Number(req.params.id);
  return attempt(req, res, `/clubs/${id}`, () => db.q('membershipWithdraw', [req.session.user.id, id]), 'You withdrew from the club.');
}));

// ---------- events ----------
router.get('/events', student, wrap(async (req, res) => {
  const isDate = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s || '');
  const f = { from: isDate(req.query.from) ? req.query.from : '', to: isDate(req.query.to) ? req.query.to : '',
    club: Number(req.query.club) || 0, category: C.eventCategories.includes(req.query.category) ? req.query.category : '',
    q: String(req.query.q || '').trim() };
  const [events, clubs] = await Promise.all([
    db.q('browseEvents', [req.session.user.id, f.from || null, f.from || null, f.to || null, f.to || null, f.club, f.club, f.category, f.category, f.q, f.q]),
    db.q('browseClubs', [req.session.user.id, '', '', '', '', '', 'name', 'name'])]);
  res.render('student/events', { title: 'Upcoming events', events, clubs, f });
}));

router.get('/events/:id', requireLogin, wrap(async (req, res) => {
  const id = Number(req.params.id);
  const ev = await db.one('eventDetail', [id]);
  const me = req.session.user;
  if (!ev) return res.status(404).render('error', { title: 'Event not found', message: 'This event does not exist.' });
  // students only see approved / completed / cancelled events
  if (me.type === 'Student' && !['Approved', 'Completed', 'Cancelled'].includes(ev.Status)) {
    return res.status(404).render('error', { title: 'Event not found', message: 'This event is not published.' });
  }
  const [reg, fb, feedbackList] = await Promise.all([
    me.type === 'Student' ? db.one('myRegistration', [me.id, id]) : null,
    me.type === 'Student' ? db.one('myFeedback', [me.id, id]) : null,
    db.q('eventFeedbackList', [id])]);
  res.render('student/event', { title: ev.Title, ev, reg, fb, feedbackList, started: new Date(ev.StartDateTime.replace(' ', 'T')) <= new Date() });
}));

router.post('/events/:id/register', student, wrap(async (req, res) => {
  const id = Number(req.params.id); const me = req.session.user.id;
  const reg = await db.one('myRegistration', [me, id]);
  const ev = await db.one('eventDetail', [id]);
  if (!ev || new Date(ev.StartDateTime.replace(' ', 'T')) <= new Date()) { flash(req, 'error', 'Registration is closed for this event.'); return res.redirect(`/events/${id}`); }
  if (reg && reg.Status === 'Registered') { flash(req, 'error', 'You are already registered.'); return res.redirect(`/events/${id}`); }
  return attempt(req, res, `/events/${id}`, () => (reg ? db.q('registrationReactivate', [me, id]) : db.q('registrationInsert', [me, id])),
    'You are registered. See you there.');
}));

router.post('/events/:id/cancel', student, wrap(async (req, res) => {
  const id = Number(req.params.id);
  const r = await db.q('registrationCancel', [req.session.user.id, id]);
  if (r.affectedRows) flash(req, 'ok', 'Your registration was cancelled and your seat was released.');
  else flash(req, 'error', 'The registration cannot be cancelled (the event already started).');
  return res.redirect(`/events/${id}`);
}));

router.post('/events/:id/feedback', student, wrap(async (req, res) => {
  const id = Number(req.params.id);
  const c = new Check(req.body).int('rating', 'Rating', { min: 1, max: 5 }).str('comment', 'Comment', { required: false, max: 1000 });
  if (!c.ok()) return fail(req, res, `/events/${id}`, c);
  return attempt(req, res, `/events/${id}`, () => db.q('feedbackUpsert', [req.session.user.id, id, c.values.rating, c.values.comment]),
    'Thank you for your feedback.');
}));

// ---------- participation ----------
router.get('/me/activity', student, wrap(async (req, res) => {
  const id = req.session.user.id;
  const [points, clubs, events, requests] = await Promise.all([
    db.one('myActivityPoints', [id]), db.q('myMemberships', [id]), db.q('myRegistrations', [id]), db.q('myClubRequests', [id])]);
  res.render('student/activity', { title: 'My activity', points, clubs, events, requests });
}));

// ---------- announcements ----------
router.get('/announcements', requireLogin, wrap(async (req, res) => {
  const me = req.session.user;
  const list = me.type === 'Student'
    ? await db.q('studentAnnouncements', [me.id, me.id, me.id, me.id])
    : await db.q('staffAnnouncements', [me.type, me.id, me.id]);
  res.render('announcements', { title: 'Announcements', list });
}));

router.post('/announcements/:id/read', student, wrap(async (req, res) => {
  await db.q('markRead', [req.session.user.id, Number(req.params.id)]);
  res.redirect('/announcements');
}));

router.post('/announcements/read-all', student, wrap(async (req, res) => {
  const me = req.session.user.id;
  const list = await db.q('studentAnnouncements', [me, me, me, me]);
  await Promise.all(list.filter((a) => !a.ReadAt).map((a) => db.q('markRead', [me, a.AnnouncementID])));
  flash(req, 'ok', 'All announcements are marked as read.');
  res.redirect('/announcements');
}));

module.exports = router;
