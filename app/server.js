// Campus Club & Event Management System - web application entry point.
const path = require('path');
const crypto = require('crypto');
const express = require('express');
const session = require('express-session');
const db = require('./src/db');
const { fmt, requireLogin } = require('./src/util');
const C = require('./src/constants');

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
// coloured status label, e.g. badge('Approved')
const badge = (status) => (status ? `<span class="badge b-${esc(String(status).toLowerCase())}">${esc(fmt.role(status))}</span>` : '');
// horizontal bar for reports: bar(value, max, label)
const bar = (value, max, label) => {
  const pct = max > 0 ? Math.max(0, Math.min(100, (Number(value) / Number(max)) * 100)) : 0;
  return `<div class="bar"><span style="width:${pct.toFixed(1)}%"></span><em>${esc(label ?? value)}</em></div>`;
};

const app = express();
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.disable('x-powered-by');

app.use(express.urlencoded({ extended: false, limit: '100kb' }));
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret: process.env.SESSION_SECRET || crypto.randomBytes(32).toString('hex'),
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'strict', maxAge: 1000 * 60 * 60 * 4 },
}));

// values available in every view
app.use(async (req, res, next) => {
  res.locals.me = req.session.user || null;
  res.locals.flash = req.session.flash || [];
  res.locals.form = req.session.formData || {};
  delete req.session.flash;
  delete req.session.formData;
  res.locals.fmt = fmt;
  res.locals.badge = badge;
  res.locals.bar = bar;
  res.locals.C = C;
  res.locals.path = req.path;
  res.locals.leaderClubs = [];
  try {
    if (req.session.user && req.session.user.type === 'Student') {
      res.locals.leaderClubs = await db.q('leaderClubs', [req.session.user.id]);
    }
  } catch (e) { return next(e); }
  return next();
});

app.use(require('./src/routes/auth'));
app.use('/account', requireLogin, require('./src/routes/account'));
app.use(require('./src/routes/student'));
app.use('/leader/:clubId', require('./src/routes/leader'));
app.use('/advisor', require('./src/routes/advisor'));
app.use('/admin', require('./src/routes/admin'));

app.get('/', requireLogin, (req, res) => {
  const home = { Student: '/student', Advisor: '/advisor', Admin: '/admin' };
  res.redirect(home[req.session.user.type]);
});

app.use((req, res) => res.status(404).render('error', { title: 'Page not found', message: 'The page you asked for does not exist.' }));

// eslint-disable-next-line no-unused-vars
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).render('error', { title: 'Something went wrong', message: 'The request could not be completed. Please try again.' });
});

const port = Number(process.env.PORT || 3000);
app.listen(port, () => console.log(`Campus Club app running at http://localhost:${port}`));
