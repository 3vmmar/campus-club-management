// Faculty Advisor functionality.
const express = require('express');
const db = require('../db');
const C = require('../constants');
const { wrap, flash, attempt, requireLogin, requireRole, Check, fail } = require('../util');

const router = express.Router();
router.use(requireLogin, requireRole('Advisor'));

router.get('/', wrap(async (req, res) => {
  const id = req.session.user.id;
  const [clubs, events, expenses] = await Promise.all([
    db.q('advisorClubs', [id]), db.q('advisorPendingEvents', [id]), db.q('advisorPendingExpenses', [id])]);
  res.render('advisor/dashboard', { title: 'Home', clubs, events, expenses });
}));

router.get('/clubs/:id', wrap(async (req, res) => {
  const id = Number(req.params.id); const me = req.session.user.id;
  if (!(await db.one('advisorIsClubAdvisor', [id, me]))) return res.status(403).render('error', { title: 'Not allowed', message: 'You do not supervise this club.' });
  const [club, members, events, budgets, notes, stats] = await Promise.all([
    db.one('clubDetail', [id]), db.q('clubActiveMembers', [id]), db.q('clubEvents', [id]), db.q('clubBudgets', [id]),
    db.q('clubNotes', [id]), db.one('clubStats', [id, id, id, id, id])]);
  res.render('advisor/club', { title: club.Name, club, members, events, budgets, notes, stats });
}));

router.post('/clubs/:id/notes', wrap(async (req, res) => {
  const id = Number(req.params.id);
  const c = new Check(req.body).oneOf('noteType', 'Type', C.noteTypes).str('content', 'Text', { min: 5, max: 1000 });
  if (!c.ok()) return fail(req, res, `/advisor/clubs/${id}`, c);
  return attempt(req, res, `/advisor/clubs/${id}`, () => db.q('noteInsert', [req.session.user.id, id, c.values.noteType, c.values.content]),
    'Your note was saved. The club leaders can see it on their dashboard.');
}));

router.get('/events', wrap(async (req, res) => {
  const id = req.session.user.id;
  const [pending, decided] = await Promise.all([db.q('advisorPendingEvents', [id]), db.q('advisorDecidedEvents', [id])]);
  res.render('advisor/events', { title: 'Event approvals', pending, decided });
}));

router.post('/events/:id/decide', wrap(async (req, res) => {
  const status = req.body.decision === 'approve' ? 'Approved' : 'Rejected';
  const c = new Check(req.body).str('comment', 'Comment', { required: status === 'Rejected', max: 500 });
  if (!c.ok()) return fail(req, res, '/advisor/events', c);
  return attempt(req, res, '/advisor/events', async () => {
    const r = await db.q('eventDecide', [status, req.session.user.id, c.values.comment || 'Approved.', Number(req.params.id)]);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This proposal was already decided.' });
  }, status === 'Approved' ? 'The event is approved and open for registration.' : 'The event was rejected.');
}));

router.get('/expenses', wrap(async (req, res) => {
  const id = req.session.user.id;
  const [pending, decided] = await Promise.all([db.q('advisorPendingExpenses', [id]), db.q('advisorDecidedExpenses', [id])]);
  res.render('advisor/expenses', { title: 'Expense approvals', pending, decided });
}));

router.post('/expenses/:id/decide', wrap(async (req, res) => {
  const status = req.body.decision === 'approve' ? 'Approved' : 'Rejected';
  const c = new Check(req.body).str('justification', 'Justification', { min: 3, max: 500 });
  if (!c.ok()) return fail(req, res, '/advisor/expenses', c);
  return attempt(req, res, '/advisor/expenses', async () => {
    const r = await db.q('expenseDecide', [status, req.session.user.id, c.values.justification, Number(req.params.id)]);
    if (!r.affectedRows) throw Object.assign(new Error('x'), { code: 'ER_SIGNAL_EXCEPTION', sqlMessage: 'This request was already decided.' });
  }, `The expense was ${status.toLowerCase()}.`);
}));

router.get('/reports', wrap(async (req, res) => {
  const id = req.session.user.id;
  const [feedback, budgets, clubs] = await Promise.all([db.q('advisorFeedback', [id]), db.q('advisorBudgets', [id]), db.q('advisorClubs', [id])]);
  res.render('advisor/reports', { title: 'Feedback & budgets', feedback, budgets, clubs });
}));

module.exports = router;
