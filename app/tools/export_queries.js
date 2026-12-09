/*
 * Writes every SQL statement the application runs (src/queries.js) into
 * ../database/mysql/03_application_queries.sql, grouped by user type.
 * Usage: npm run queries
 */
const fs = require('fs');
const path = require('path');
const queries = require('../src/queries');

const all = queries.queries || queries;
const areas = ['Accounts', 'Student', 'Club Leader', 'Faculty Advisor', 'Admin', 'Reports'];
const byArea = new Map(areas.map((a) => [a, []]));
for (const [name, q] of Object.entries(all)) {
  if (!q || !q.sql) continue;
  if (!byArea.has(q.area)) byArea.set(q.area, []);
  byArea.get(q.area).push([name, q]);
}

const total = [...byArea.values()].reduce((s, l) => s + l.length, 0);
const out = [];
out.push('/* =====================================================================');
out.push('   Campus Club & Event Management System - application queries (MySQL)');
out.push('   CSAI 202 - Introduction to Database Systems - Fall 2026');
out.push('');
out.push(`   All ${total} SQL statements used by the web application, generated from`);
out.push('   app/src/queries.js (npm run queries). Do not edit by hand.');
out.push('   Each "?" is a parameter bound by the application (prepared statement),');
out.push('   so user input is never concatenated into SQL.');
out.push('   Business rules enforced by triggers are in 01_create_database.sql.');
out.push('   ===================================================================== */');
out.push('USE CampusClubDB;');
let n = 0;
for (const [area, list] of byArea) {
  if (!list.length) continue;
  out.push('', '-- =====================================================================');
  out.push(`-- ${area.toUpperCase()} (${list.length} statements)`);
  out.push('-- =====================================================================');
  for (const [name, q] of list) {
    n++;
    const sql = q.sql.split('\n').map((l) => l.replace(/^ {10}/, '       ')).join('\n').trim();
    out.push('', `-- Q${String(n).padStart(3, '0')}  ${q.title}  [${name}]`, `${sql};`);
  }
}
const file = path.join(__dirname, '..', '..', 'database', 'mysql', '03_application_queries.sql');
fs.writeFileSync(file, out.join('\n') + '\n');
console.log(`Wrote ${n} statements to ${path.relative(process.cwd(), file)}`);
