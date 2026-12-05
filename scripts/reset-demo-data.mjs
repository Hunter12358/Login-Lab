import { createRequire } from 'node:module';
import { existsSync, readFileSync } from 'node:fs';
import { dirname, isAbsolute, join, relative, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const backendDir = join(projectRoot, 'backend');
const envPath = join(backendDir, '.env');
const require = createRequire(join(backendDir, 'package.json'));
const Database = require('better-sqlite3');

function envValue(name) {
  if (process.env[name] !== undefined) return process.env[name];
  if (!existsSync(envPath)) return undefined;
  const line = readFileSync(envPath, 'utf8')
    .split(/\r?\n/)
    .find((entry) => new RegExp(`^\\s*${name}\\s*=`).test(entry));
  return line?.split('=').slice(1).join('=').trim().replace(/^['"]|['"]$/g, '');
}

const configuredPath = envValue('DATABASE_PATH') ?? './data/loginlab.sqlite';
if (configuredPath === ':memory:') throw new Error('Cannot reset an in-memory database.');
const databasePath = resolve(isAbsolute(configuredPath) ? configuredPath : join(backendDir, configuredPath));
const relativePath = relative(backendDir, databasePath);
if (relativePath === '..' || relativePath.startsWith(`..${sep}`) || isAbsolute(relativePath)) {
  throw new Error('For safety, the reset script only operates on a database inside the backend folder.');
}
if (!existsSync(databasePath)) {
  console.log('No local database exists yet. Start the backend once to create and seed a clean demo database.');
  process.exit(0);
}

const db = new Database(databasePath);
try {
  const requiredTables = ['users', 'security_settings', 'login_events', 'simulation_attempts', 'simulation_runs', 'simulation_comparisons'];
  const tables = new Set(db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all().map((row) => row.name));
  const missing = requiredTables.filter((table) => !tables.has(table));
  if (missing.length) throw new Error(`Database is missing expected LoginLab tables: ${missing.join(', ')}.`);

  const timestamp = new Date().toISOString().replace(/[-:.TZ]/g, '').slice(0, 14);
  const backupPath = `${databasePath}.before-demo-reset-${timestamp}.sqlite`;
  await db.backup(backupPath);

  const counts = Object.fromEntries(
    ['login_events', 'simulation_attempts', 'simulation_runs', 'simulation_comparisons']
      .map((table) => [table, db.prepare(`SELECT COUNT(*) AS count FROM ${table}`).get().count]),
  );
  const reset = db.transaction(() => {
    db.exec('DELETE FROM login_events; DELETE FROM simulation_attempts; DELETE FROM simulation_runs; DELETE FROM simulation_comparisons;');
    db.exec('UPDATE users SET failedLoginCount = 0, lockedUntil = NULL;');
    db.exec(`UPDATE security_settings SET
      rateLimitEnabled = 1,
      accountLockoutEnabled = 1,
      suspiciousLoginDetectionEnabled = 1,
      maxFailedAttempts = 5,
      lockoutDurationMinutes = 15,
      rateLimitWindowSeconds = 60,
      maxRequestsPerWindow = 10,
      updatedAt = CURRENT_TIMESTAMP;`);
  });
  reset();
  console.log(JSON.stringify({ result: 'reset', removedRecords: counts, preserved: ['user accounts', 'password hashes'], settings: 'restored to defaults', backupPath }, null, 2));
} finally {
  db.close();
}
