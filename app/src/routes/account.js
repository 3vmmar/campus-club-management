// Own account: profile and password (every user type).
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const { wrap, flash, Check, fail, attempt } = require('../util');

const router = express.Router();

router.get('/', wrap(async (req, res) => {
  const me = req.session.user;
  const user = await db.one('userById', [me.id]);
  const detailQuery = { Student: 'studentProfile', Advisor: 'advisorProfile', Admin: 'adminProfile' }[me.type];
  const details = await db.one(detailQuery, [me.id]);
  res.render('account/profile', { title: 'My account', user, details });
}));

router.post('/', wrap(async (req, res) => {
  const c = new Check(req.body).str('firstName', 'First name', { max: 50 }).str('lastName', 'Last name', { max: 50 })
    .email('email', 'E-mail').str('phone', 'Phone', { required: false, max: 20, pattern: /^[0-9+ -]{7,20}$/, patternMsg: 'Phone must contain digits only.' });
  if (!c.ok()) return fail(req, res, '/account', c);
  const v = c.values;
  return attempt(req, res, '/account', async () => {
    await db.q('userUpdateProfile', [v.firstName, v.lastName, v.email, v.phone, req.session.user.id]);
    req.session.user.name = `${v.firstName} ${v.lastName}`;
  }, 'Your details were saved.');
}));

router.get('/password', (req, res) => res.render('account/password', { title: 'Change password' }));

router.post('/password', wrap(async (req, res) => {
  const me = req.session.user;
  const user = await db.one('userById', [me.id]);
  const c = new Check(req.body).password('newPassword', 'New password');
  if (!(await bcrypt.compare(String(req.body.currentPassword || ''), user.PasswordHash))) c.errors.push('The current password is wrong.');
  if (req.body.newPassword !== req.body.newPassword2) c.errors.push('The two new passwords do not match.');
  if (req.body.newPassword && req.body.newPassword === req.body.currentPassword) c.errors.push('The new password must be different from the current one.');
  if (!c.ok()) return fail(req, res, '/account/password', c);
  await db.q('userUpdatePassword', [await bcrypt.hash(c.values.newPassword, 10), me.id]);
  me.mustChangePassword = false;
  flash(req, 'ok', 'Your password was changed.');
  return res.redirect({ Admin: '/admin', Advisor: '/advisor', Student: '/student' }[req.session.user.type] || '/');
}));

module.exports = router;
