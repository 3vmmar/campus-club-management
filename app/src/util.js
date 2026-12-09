// Shared helpers: async route wrapper, access control, validation, formatting.
const db = require('./db');

const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

function flash(req, type, text) {
  req.session.flash = req.session.flash || [];
  req.session.flash.push({ type, text });
}

// Runs a database action; on a business-rule error shows the message and
// redirects back instead of failing the request.
async function attempt(req, res, back, fn, okMessage) {
  try {
    await fn();
    if (okMessage) flash(req, 'ok', okMessage);
  } catch (err) {
    const msg = db.friendlyError(err);
    if (!msg) throw err;
    flash(req, 'error', msg);
  }
  return res.redirect(back);
}

function requireLogin(req, res, next) {
  if (!req.session.user) return res.redirect('/login');
  if (req.session.user.mustChangePassword && !['/account/password', '/logout'].includes(req.originalUrl.split('?')[0])) {
    flash(req, 'error', 'Please choose a new password before you continue.');
    return res.redirect('/account/password');
  }
  return next();
}

const requireRole = (...types) => (req, res, next) => {
  if (!req.session.user) return res.redirect('/login');
  if (!types.includes(req.session.user.type)) return res.status(403).render('error', { title: 'Not allowed', message: 'Your account type cannot open this page.' });
  return next();
};

// Club Leader = student with an active board role in this club.
const requireLeader = wrap(async (req, res, next) => {
  const u = req.session.user;
  const clubId = Number(req.params.clubId);
  const row = u && u.type === 'Student' ? await db.one('leaderCheck', [u.id, clubId]) : null;
  if (!row) return res.status(403).render('error', { title: 'Not allowed', message: 'Only an active board member of this club can manage it.' });
  req.club = { ClubID: clubId, Name: row.Name, Role: row.Role };
  res.locals.club = req.club;
  return next();
});

// ---------- validation ----------
class Check {
  constructor(body) { this.body = body || {}; this.errors = []; this.values = {}; }
  str(name, label, { required = true, min = 0, max = 255, pattern = null, patternMsg = null } = {}) {
    const v = String(this.body[name] ?? '').trim();
    if (!v) { if (required) this.errors.push(`${label} is required.`); this.values[name] = null; return this; }
    if (v.length < min) this.errors.push(`${label} must be at least ${min} characters.`);
    if (v.length > max) this.errors.push(`${label} must be at most ${max} characters.`);
    if (pattern && !pattern.test(v)) this.errors.push(patternMsg || `${label} has an invalid format.`);
    this.values[name] = v; return this;
  }
  email(name, label, opts = {}) { return this.str(name, label, { max: 100, pattern: /^[^\s@]+@[^\s@]+\.[^\s@]+$/, patternMsg: `${label} must be a valid e-mail address.`, ...opts }); }
  int(name, label, { required = true, min = -Infinity, max = Infinity } = {}) {
    const raw = String(this.body[name] ?? '').trim();
    if (!raw) { if (required) this.errors.push(`${label} is required.`); this.values[name] = null; return this; }
    const v = Number(raw);
    if (!Number.isInteger(v)) this.errors.push(`${label} must be a whole number.`);
    else if (v < min || v > max) this.errors.push(`${label} must be between ${min} and ${max}.`);
    this.values[name] = v; return this;
  }
  money(name, label, { min = 0, max = 10000000 } = {}) {
    const raw = String(this.body[name] ?? '').trim();
    const v = Number(raw);
    if (!raw) this.errors.push(`${label} is required.`);
    else if (!/^\d+(\.\d{1,2})?$/.test(raw) || Number.isNaN(v)) this.errors.push(`${label} must be an amount like 1500 or 1500.50.`);
    else if (v < min || v > max) this.errors.push(`${label} must be between ${min} and ${max}.`);
    this.values[name] = v; return this;
  }
  oneOf(name, label, allowed, { required = true } = {}) {
    const v = String(this.body[name] ?? '').trim();
    if (!v) { if (required) this.errors.push(`${label} is required.`); this.values[name] = null; return this; }
    if (!allowed.includes(v)) this.errors.push(`${label} has an invalid value.`);
    this.values[name] = v; return this;
  }
  datetime(name, label, { required = true, future = false } = {}) {
    const raw = String(this.body[name] ?? '').trim();
    if (!raw) { if (required) this.errors.push(`${label} is required.`); this.values[name] = null; return this; }
    if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(raw) || Number.isNaN(new Date(raw).getTime())) { this.errors.push(`${label} is not a valid date and time.`); return this; }
    if (future && new Date(raw) <= new Date()) this.errors.push(`${label} must be in the future.`);
    this.values[name] = raw.replace('T', ' ') + ':00'; return this;
  }
  password(name, label) {
    const v = String(this.body[name] ?? '');
    if (v.length < 8) this.errors.push(`${label} must be at least 8 characters.`);
    else if (!/[A-Za-z]/.test(v) || !/\d/.test(v)) this.errors.push(`${label} must contain letters and numbers.`);
    this.values[name] = v; return this;
  }
  ok() { return this.errors.length === 0; }
}

function fail(req, res, back, check) {
  check.errors.forEach((e) => flash(req, 'error', e));
  req.session.formData = req.body;
  return res.redirect(back);
}

// fiscal year = academic year start (September)
function fiscalYearOf(dateStr) {
  const d = new Date(String(dateStr).replace(' ', 'T'));
  return d.getMonth() >= 8 ? d.getFullYear() : d.getFullYear() - 1;
}

// ---------- view formatting ----------
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
function fmtDate(s) { if (!s) return '-'; const [d] = String(s).split(' '); const [y, m, dd] = d.split('-'); return `${Number(dd)} ${MONTHS[Number(m) - 1]} ${y}`; }
function fmtDateTime(s) { if (!s) return '-'; const t = String(s).split(' ')[1]; return `${fmtDate(s)}${t ? ', ' + t.slice(0, 5) : ''}`; }
function fmtTime(s) { if (!s) return ''; const t = String(s).split(' ')[1]; return t ? t.slice(0, 5) : ''; }
function fmtMoney(n) { if (n === null || n === undefined) return '-'; return Number(n).toLocaleString('en-US', { minimumFractionDigits: 0, maximumFractionDigits: 2 }) + ' EGP'; }
function toInput(s) { return s ? String(s).slice(0, 16).replace(' ', 'T') : ''; }
const ROLE_LABEL = { VicePresident: 'Vice-President' };
const roleLabel = (r) => ROLE_LABEL[r] || r;

module.exports = { wrap, flash, attempt, requireLogin, requireRole, requireLeader, Check, fail, fiscalYearOf,
  fmt: { date: fmtDate, dateTime: fmtDateTime, time: fmtTime, money: fmtMoney, toInput, role: roleLabel } };
