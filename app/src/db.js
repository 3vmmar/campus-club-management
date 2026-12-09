// Database access layer: a connection pool and helpers that run the named
// queries from queries.js with bound parameters.
const mysql = require('mysql2/promise');
const Q = require('./queries');

// TLS to the database. MySQL 8+ accounts use caching_sha2_password, whose
// first login after a server restart must travel over an encrypted
// connection. MySQL generates a self-signed certificate at install time:
// for a server on this machine we encrypt without verifying it (no network
// path to intercept); for a remote server set DB_SSL_CA to its CA file.
const fs = require('fs');
const dbHost = process.env.DB_HOST || '127.0.0.1';
const isLocal = ['127.0.0.1', 'localhost', '::1'].includes(dbHost);
const ssl = process.env.DB_SSL_CA ? { ca: fs.readFileSync(process.env.DB_SSL_CA) }
  : isLocal ? { rejectUnauthorized: false } : {};

const pool = mysql.createPool({
  host: dbHost,
  ssl,
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'campusclub_app',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'CampusClubDB',
  dateStrings: true,          // DATETIME values come back as 'YYYY-MM-DD HH:MM:SS'
  connectionLimit: 10,
  charset: 'utf8mb4',
});

async function q(name, params = [], conn = pool) {
  const def = Q[name];
  if (!def) throw new Error(`Unknown query: ${name}`);
  const [rows] = await conn.query(def.sql, params);
  return rows;
}

async function one(name, params = [], conn = pool) {
  const rows = await q(name, params, conn);
  return rows[0] || null;
}

// Runs fn(conn) inside a transaction; rolls back on any error.
async function tx(fn) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const result = await fn(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

// Turns a database error into a message an end user can read.
function friendlyError(err) {
  if (!err || !err.code) return null;
  if (err.code === 'ER_SIGNAL_EXCEPTION') return err.sqlMessage;          // business-rule triggers
  if (err.code === 'ER_DUP_ENTRY') {
    const m = err.sqlMessage || '';
    if (m.includes('UQ_Users_Username')) return 'That username is already taken.';
    if (m.includes('UQ_Users_Email')) return 'That e-mail address is already registered.';
    if (m.includes('UQ_Student_StudentNumber')) return 'That student number is already registered.';
    if (m.includes('UQ_FacultyAdvisor_StaffNumber')) return 'That staff number is already registered.';
    if (m.includes('UQ_Club_Name')) return 'A club with this name already exists.';
    if (m.includes('UQ_Venue_Name')) return 'A venue with this name already exists.';
    if (m.includes('UX_Membership_OnePresident')) return 'This club already has an active President. Change the current President\'s role first.';
    if (m.includes('PK_Budget') || m.includes('Budget.PRIMARY')) return 'This club already has a budget for that fiscal year. Adjust it instead.';
    return 'This record already exists.';
  }
  if (err.code === 'ER_CHECK_CONSTRAINT_VIOLATED') return `A value is not allowed (${(err.sqlMessage.match(/'([^']+)'/) || [])[1] || 'check constraint'}).`;
  if (err.code === 'ER_NO_REFERENCED_ROW_2') return 'A referenced record does not exist.';
  if (err.code === 'ER_ROW_IS_REFERENCED_2') return 'This record is still in use and cannot be removed.';
  return null;
}

module.exports = { pool, q, one, tx, friendlyError };
