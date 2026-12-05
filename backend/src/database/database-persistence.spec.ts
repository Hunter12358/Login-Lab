import { existsSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { isAbsolute, join, resolve, sep } from 'node:path';
import { randomUUID } from 'node:crypto';
import { DataSource } from 'typeorm';
import { User } from './entities/user.entity.js';

describe('SQLite persistence', () => {
  it('keeps account data when a new connection opens the same database file', async () => {
    const databasePath = join(tmpdir(), `loginlab-persistence-${randomUUID()}.sqlite`);
    let first: DataSource | undefined;
    let second: DataSource | undefined;
    try {
      first = new DataSource({
        type: 'better-sqlite3',
        database: databasePath,
        entities: [User],
        synchronize: true,
      });
      await first.initialize();
      const user = await first.getRepository(User).save({
        username: 'persisted.user',
        displayName: 'Persisted User',
        passwordHash: 'hash-only',
        failedLoginCount: 2,
        lockedUntil: null,
      });
      await first.destroy();
      first = undefined;

      second = new DataSource({
        type: 'better-sqlite3',
        database: databasePath,
        entities: [User],
        synchronize: true,
      });
      await second.initialize();
      const loaded = await second.getRepository(User).findOneByOrFail({ id: user.id });
      expect(loaded.username).toBe('persisted.user');
      expect(loaded.failedLoginCount).toBe(2);
    } finally {
      if (first?.isInitialized) await first.destroy();
      if (second?.isInitialized) await second.destroy();
      const resolvedPath = resolve(databasePath);
      const resolvedTemp = resolve(tmpdir()) + sep;
      if (isAbsolute(resolvedPath) && resolvedPath.startsWith(resolvedTemp) && existsSync(resolvedPath)) {
        rmSync(resolvedPath);
      }
    }
  });
});
