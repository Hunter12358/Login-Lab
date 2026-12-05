import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const [databasePath] = process.argv.slice(2);
if (!databasePath) {
  process.stderr.write('Usage: node scripts/export-database-for-ai.mjs <database-path>\n');
  process.exit(2);
}

const absolutePath = path.resolve(databasePath);
const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const backendRequire = createRequire(path.join(projectRoot, 'backend', 'package.json'));
const Database = backendRequire('better-sqlite3');
const database = new Database(absolutePath, { readonly: true, fileMustExist: true });
const quoteIdentifier = (identifier) => `"${identifier.replaceAll('"', '""')}"`;

try {
  const tables = database
    .prepare("SELECT name, sql FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name")
    .all();

  const snapshot = {
    databasePath: path.relative(projectRoot, absolutePath).replaceAll(path.sep, '/'),
    exportedAt: new Date().toISOString(),
    note: 'Read-only SQLite export. Password hashes and secret/token-like columns are redacted.',
    tables: tables.map(({ name, sql }) => {
      const quoted = quoteIdentifier(name);
      const columns = database.prepare(`PRAGMA table_info(${quoted})`).all();
      const rows = database.prepare(`SELECT * FROM ${quoted}`).all();
      const safeRows = rows.map((row) =>
        Object.fromEntries(
          Object.entries(row).map(([key, value]) => {
            if (/(password.?hash|secret|token|api.?key|private.?key|credential)/i.test(key)) {
              return [key, '[REDACTED]'];
            }
            if (Buffer.isBuffer(value)) return [key, { base64: value.toString('base64') }];
            return [key, value];
          }),
        ),
      );
      return { name, schema: sql, columns, rowCount: safeRows.length, rows: safeRows };
    }),
  };

  process.stdout.write(`${JSON.stringify(snapshot, null, 2)}\n`);
} finally {
  database.close();
}
