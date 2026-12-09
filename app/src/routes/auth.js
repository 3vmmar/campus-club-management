// Sign-up (students), login and logout.
const express = require('express');
const bcrypt = require('bcryptjs');
const db = require('../db');
const C = require('../constants');
const { wrap, flash, Check, fail } = require('../util');

const router = express.Router();

router.get('/login', (req, res) => {
  if (req.session.user) return res.redirect('/');
  res.render('auth/login', { title: 'Log in' });
});

router.post('/login', wrap(async (req, res) => {
  const username = String(req.body.username || '').trim();
  const password = String(req.body.password || '');
  const user = username ? await db.one('userByUsername', [username]) : null;
  const ok = user && await bcrypt.compare(password, user.PasswordHash);
  if (!ok) {
    flash(req, 'error', 'Wrong username or password.');
    req.session.formData = { username };
    return res.redirect('/login');
  }
  if (user.AccountStatus !== 'Active') {
    flash(req, 'error', 'This account is deactivated. Please contact the student affairs office.');
    return res.redirect('/login');
  }
  await db.q('userTouchLogin', [user.UserID]);
  req.session.regenerate((err) => {
    if (err) throw err;
    req.session.user = {
      id: user.UserID, username: user.Username, name: `${user.FirstName} ${user.LastName}`,
      type: user.UserType, mustChangePassword: !!user.MustChangePassword,
    };
    if (user.MustChangePassword) {
      flash(req, 'error', 'This is a temporary password. Please choose a new password now.');
      return res.redirect('/account/password');
    }
    return res.redirect('/');
  });
}));

router.post('/logout', (req, res) => {
  req.session.destroy(() => res.redirect('/login'));
});

router.get('/signup', (req, res) => {
  if (req.session.user) return res.redirect('/');
  res.render('auth/signup', { title: 'Student sign-up' });
});

router.post('/signup', wrap(async (req, res) => {
  const c = new Check(req.body)
    .str('firstName', 'First name', { max: 50 }).str('lastName', 'Last name', { max: 50 })
    .str('username', 'Username', { min: 3, max: 50, pattern: /^[a-zA-Z0-9._-]+$/, patternMsg: 'Username may contain letters, digits, dots, dashes and underscores only.' })
    .email('email', 'E-mail').str('phone', 'Phone', { required: false, max: 20, pattern: /^[0-9+ -]{7,20}$/, patternMsg: 'Phone must contain digits only.' })
    .str('studentNumber', 'Student number', { pattern: /^\d{9}$/, patternMsg: 'Student number must be exactly 9 digits.' })
    .oneOf('major', 'Major', C.majors).int('academicYear', 'Academic year', { min: 1, max: 6 })
    .password('password', 'Password');
  if (req.body.password !== req.body.password2) c.errors.push('The two passwords do not match.');
  if (!c.ok()) return fail(req, res, '/signup', c);
  const v = c.values;
  try {
    const hash = await bcrypt.hash(v.password, 10);
    await db.tx(async (conn) => {
      const r = await db.q('userInsert', [v.username, hash, v.firstName, v.lastName, v.email, v.phone, 'Student', 0], conn);
      const year = new Date().getFullYear() - v.academicYear + (new Date().getMonth() >= 8 ? 1 : 0);
      await db.q('studentInsert', [r.insertId, v.studentNumber, v.major, v.academicYear, `${year}-09-01`], conn);
    });
  } catch (err) {
    const msg = db.friendlyError(err);
    if (!msg) throw err;
    flash(req, 'error', msg);
    req.session.formData = { ...req.body, password: '', password2: '' };
    return res.redirect('/signup');
  }
  flash(req, 'ok', 'Your account was created. You can log in now.');
  return res.redirect('/login');
}));

module.exports = router;
