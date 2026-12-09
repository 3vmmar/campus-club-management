// Admin (student affairs) functionality.
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const C = require('../constants');
const { wrap, flash, attempt, requireLogin, requireRole, Check, fail, fiscalYearOf } = require('../util');

const router = express.Router();
router.use(requireLogin, requireRole('Admin'));

const currentFY = () => fiscalYearOf(new Date().toISOString().slice(0, 10));

router.get('/', wrap(async (req, res) => {
  const fy = currentFY();
  const [k, clubs, bookings, events] = await Promise.all([
    db.one('adminKpis', [fy, fy]), db.q('adminClubs', ['Pending', 'Pending']), db.q('adminBookingQueue'), db.q('rptEventsPerMonth')]);
  res.render('admin/dashboard', { title: 'Home', k, fy, pendingClubs: clubs, bookings, months: events });
}));

// ---------- accounts ----------
router.get('/users', wrap(async (req, res) => {
  const f = { q: String(req.query.q || '').trim(), type: ['Student', 'Admin', 'Advisor'].includes(req.query.type) ? req.query.type : '',
    status: ['Active', 'Inactive'].includes(req.query.status) ? req.query.status : '' };
  const users = await db.q('adminUsers', [f.q, f.q, f.q, f.type, f.type, f.status, f.status]);
  res.render('admin/users', { title: 'User accounts', users, f });
}));

router.post('/users/:id/status', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const status = req.body.status === 'Inactive' ? 'Inactive' : 'Active';
  if (id === req.session.user.id) { flash(req, 'error', 'You cannot deactivate your own account.'); return res.redirect('/admin/users'); }
  return attempt(req, res, req.get('Referer') && req.get('Referer').includes('/admin/users') ? req.get('Referer') : '/admin/users',
    () => db.q('userSetStatus', [status, id]), `The account is now ${status.toLowerCase()}.`);
}));

router.get('/users/new', (req, res) => {
  const type = req.query.type === 'Advisor' ? 'Advisor' : 'Admin';
  res.render('admin/user_new', { title: type === 'Admin' ? 'Create an admin' : 'Create a faculty advisor', type });
});

router.post('/users/new', wrap(async (req, res) => {
  const type = req.body.type === 'Advisor' ? 'Advisor' : 'Admin';
  const back = `/admin/users/new?type=${type}`;
  const c = new Check(req.body).str('firstName', 'First name', { max: 50 }).str('lastName', 'Last name', { max: 50 })
    .str('username', 'Username', { min: 3, max: 50, pattern: /^[a-zA-Z0-9._-]+$/, patternMsg: 'Username may contain letters, digits, dots, dashes and underscores only.' })
    .email('email', 'E-mail').str('phone', 'Phone', { required: false, max: 20, pattern: /^[0-9+ -]{7,20}$/ })
    .password('password', 'Temporary password');
  if (type === 'Admin') c.str('position', 'Position', { max: 60 }).str('office', 'Office', { required: false, max: 60 });
  else c.str('staffNumber', 'Staff number', { max: 15 }).str('title', 'Academic title', { max: 30 }).str('department', 'Department', { max: 60 }).str('office', 'Office', { required: false, max: 60 });
  if (!c.ok()) return fail(req, res, back, c);
  const v = c.values;
  try {
    const hash = await bcrypt.hash(v.password, 10);
    await db.tx(async (conn) => {
      // MustChangePassword = 1: the new user must replace the temporary password
      const r = await db.q('userInsert', [v.username, hash, v.firstName, v.lastName, v.email, v.phone, type, 1], conn);
      if (type === 'Admin') await db.q('adminInsert', [r.insertId, v.position, v.office, req.session.user.id], conn);
      else await db.q('advisorInsert', [r.insertId, v.staffNumber, v.title, v.department, v.office], conn);
    });
  } catch (err) {
    const msg = db.friendlyError(err); if (!msg) throw err;
    flash(req, 'error', msg); req.session.formData = { ...req.body, password: '' }; return res.redirect(back);
  }
  flash(req, 'ok', `The ${type === 'Admin' ? 'admin' : 'advisor'} account "${v.username}" was created. They must change the temporary password at the first login.`);
  return res.redirect('/admin/users');
}));

// ---------- clubs ----------
router.get('/clubs', wrap(async (req, res) => {
  const status = ['Pending', 'Active', 'Suspended', 'Closed', 'Rejected'].includes(req.query.status) ? req.query.status : '';
  const [clubs, advisors] = await Promise.all([db.q('adminClubs', [status, status]), db.q('advisorsList')]);
  res.render('admin/clubs', { title: 'Clubs', clubs, advisors, status });
}));

router.get('/clubs/:id', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const club = await db.one('clubDetail', [id]);
  if (!club) return res.status(404).render('error', { title: 'Club not found', message: 'This club does not exist.' });
  const [advisors, board, budgets, notes, events] = await Promise.all([
    db.q('advisorsList'), db.q('clubBoard', [id]), db.q('clubBudgets', [id]), db.q('clubNotes', [id]), db.q('clubEvents', [id])]);
  res.render('admin/club', { title: club.Name, club, advisors, board, budgets, notes, events, fy: currentFY() });
}));

router.post('/clubs/:id/decide', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const approve = req.body.decision === 'approve';
  return attempt(req, res, `/admin/clubs/${id}`, () => db.tx(async (conn) => {
    const r = await db.q('clubDecide', [approve ? 'Active' : 'Rejected', req.session.user.id, id], conn);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This request was already decided.' });
    if (approve) await db.q('founderBecomesPresident', [id], conn);
  }), approve ? 'The club is active. Its founder is now the President. Assign an advisor and a budget next.' : 'The club request was rejected.');
}));

router.post('/clubs/:id/status', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const status = ['Active', 'Suspended', 'Closed'].includes(req.body.status) ? req.body.status : null;
  if (!status) { flash(req, 'error', 'Invalid status.'); return res.redirect(`/admin/clubs/${id}`); }
  return attempt(req, res, `/admin/clubs/${id}`, async () => {
    const r = await db.q('clubSetStatus', [status, id]);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'Only active or suspended clubs can change status.' });
  }, `The club is now ${status.toLowerCase()}.`);
}));

router.post('/clubs/:id/advisor', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const c = new Check(req.body).int('advisorId', 'Advisor', { min: 1 });
  if (!c.ok()) return fail(req, res, `/admin/clubs/${id}`, c);
  return attempt(req, res, req.body.back === 'list' ? '/admin/clubs' : `/admin/clubs/${id}`,
    () => db.q('clubAssignAdvisor', [c.values.advisorId, id]), 'The faculty advisor was assigned.');
}));

// ---------- budgets ----------
router.get('/budgets', wrap(async (req, res) => {
  const years = (await db.q('budgetYears')).map((r) => r.FiscalYear);
  const fy = Number(req.query.fy) || currentFY();
  if (!years.includes(fy)) years.unshift(fy);
  const [rows, byCat] = await Promise.all([db.q('adminBudgets', [fy, fy]), db.q('rptSpendingByCategory', [fy])]);
  res.render('admin/budgets', { title: 'Budgets', rows, byCat, fy, years: [...new Set([currentFY() + 1, ...years])].sort((a, b) => b - a) });
}));

router.post('/budgets', wrap(async (req, res) => {
  const c = new Check(req.body).int('clubId', 'Club', { min: 1 }).int('fy', 'Fiscal year', { min: 2000, max: 2100 })
    .money('amount', 'Amount', { min: 0, max: 10000000 }).str('notes', 'Notes', { required: false, max: 500 });
  const back = `/admin/budgets?fy=${Number(req.body.fy) || ''}`;
  if (!c.ok()) return fail(req, res, back, c);
  const v = c.values;
  return attempt(req, res, back, async () => {
    const exists = await db.one('budgetExists', [v.clubId, v.fy]);
    if (exists) await db.q('budgetAdjust', [v.amount, req.session.user.id, v.notes, v.clubId, v.fy]);
    else await db.q('budgetInsert', [v.clubId, v.fy, v.amount, req.session.user.id, v.notes]);
  }, 'The budget was saved.');
}));

// ---------- venues ----------
router.get('/venues', wrap(async (req, res) => {
  const venues = await db.q('adminVenues');
  res.render('admin/venues', { title: 'Venues', venues });
}));

router.get('/venues/new', (req, res) => res.render('admin/venue_form', { title: 'Add a venue', venue: null }));
router.get('/venues/:id/edit', wrap(async (req, res) => {
  const venue = await db.one('venueById', [Number(req.params.id)]);
  if (!venue) return res.status(404).render('error', { title: 'Venue not found', message: 'This venue does not exist.' });
  res.render('admin/venue_form', { title: `Edit ${venue.Name}`, venue });
}));

async function saveVenue(req, res, id) {
  const back = id ? `/admin/venues/${id}/edit` : '/admin/venues/new';
  const c = new Check(req.body).str('name', 'Name', { min: 3, max: 80 }).oneOf('venueType', 'Type', C.venueTypes)
    .str('building', 'Building', { max: 50 }).str('roomNumber', 'Room number', { required: false, max: 15 }).int('capacity', 'Capacity', { min: 1, max: 10000 });
  if (!c.ok()) return fail(req, res, back, c);
  const v = c.values;
  const facilities = [].concat(req.body.facilities || []).map((x) => String(x).trim()).filter(Boolean)
    .concat(String(req.body.otherFacilities || '').split(',').map((x) => x.trim()).filter(Boolean))
    .map((x) => x.slice(0, 40));
  const unique = [...new Set(facilities)];
  return attempt(req, res, '/admin/venues', () => db.tx(async (conn) => {
    let venueId = id;
    if (id) await db.q('venueUpdate', [v.name, v.venueType, v.building, v.roomNumber, v.capacity, id], conn);
    else venueId = (await db.q('venueInsert', [v.name, v.venueType, v.building, v.roomNumber, v.capacity], conn)).insertId;
    await db.q('venueFacilitiesClear', [venueId], conn);
    if (unique.length) await db.q('venueFacilityInsert', [unique.map((f) => [venueId, f])], conn);
  }), id ? 'The venue was updated.' : 'The venue was added.');
}
router.post('/venues/new', wrap((req, res) => saveVenue(req, res, null)));
router.post('/venues/:id/edit', wrap((req, res) => saveVenue(req, res, Number(req.params.id))));
router.post('/venues/:id/status', wrap(async (req, res) => {
  const status = req.body.status === 'Retired' ? 'Retired' : 'Active';
  return attempt(req, res, '/admin/venues', () => db.q('venueSetStatus', [status, Number(req.params.id)]),
    status === 'Retired' ? 'The venue is retired and can no longer be booked.' : 'The venue is active again.');
}));

// ---------- bookings ----------
router.get('/bookings', wrap(async (req, res) => {
  const [queue, upcoming] = await Promise.all([db.q('adminBookingQueue'), db.q('adminBookingsUpcoming')]);
  res.render('admin/bookings', { title: 'Venue bookings', queue, upcoming });
}));

router.post('/bookings/:id/decide', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const decision = ['confirm', 'reject', 'override'].includes(req.body.decision) ? req.body.decision : null;
  const note = String(req.body.note || '').trim().slice(0, 500) || null;
  if (!decision) { flash(req, 'error', 'Invalid decision.'); return res.redirect('/admin/bookings'); }
  if (decision === 'reject' && !note) { flash(req, 'error', 'Please give a reason when rejecting a booking.'); return res.redirect('/admin/bookings'); }
  return attempt(req, res, '/admin/bookings', () => db.tx(async (conn) => {
    const b = await db.one('bookingById', [id], conn);
    if (!b || b.Status !== 'Requested') throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This request was already handled.' });
    if (decision === 'override') {
      await db.q('bookingOverrideConflicts', [req.session.user.id, `Overridden by booking #${id}.`, b.VenueID, id, b.EndTime, b.StartTime], conn);
    }
    await db.q('bookingDecide', [decision === 'reject' ? 'Rejected' : 'Confirmed', req.session.user.id, note || (decision === 'override' ? 'Confirmed by override.' : 'Confirmed.'), id], conn);
  }), decision === 'reject' ? 'The booking was rejected.' : (decision === 'override' ? 'The booking was confirmed and the conflicting bookings were overridden.' : 'The booking was confirmed.'));
}));

// ---------- announcements ----------
router.get('/announcements', wrap(async (req, res) => {
  const list = await db.q('adminAnnouncements');
  res.render('admin/announcements', { title: 'Announcements', list });
}));

router.post('/announcements', wrap(async (req, res) => {
  const c = new Check(req.body).oneOf('audience', 'Audience', Object.keys(C.adminAudiences)).str('title', 'Title', { min: 3, max: 150 }).str('body', 'Message', { min: 5, max: 4000 });
  if (!c.ok()) return fail(req, res, '/admin/announcements', c);
  return attempt(req, res, '/admin/announcements', () => db.q('announcementInsert', [req.session.user.id, null, null, c.values.title, c.values.body, c.values.audience]),
    'The announcement was published.');
}));

// ---------- reports ----------
router.get('/reports', wrap(async (req, res) => {
  const years = (await db.q('budgetYears')).map((r) => r.FiscalYear);
  const fy = years.includes(Number(req.query.fy)) ? Number(req.query.fy) : currentFY();
  const [clubs, months, categories, budgets, spending, venues, top, majors, k] = await Promise.all([
    db.q('rptClubEngagement', [fy]), db.q('rptEventsPerMonth'), db.q('rptCategoryStats'), db.q('rptBudgetByClub', [fy]),
    db.q('rptSpendingByCategory', [fy]), db.q('rptVenueUsage'), db.q('rptTopStudents'), db.q('rptParticipationByMajor'), db.one('adminKpis', [fy, fy])]);
  res.render('admin/reports', { title: 'Reports', fy, years, clubs, months, categories, budgets, spending, venues, top, majors, k });
}));

module.exports = router;
