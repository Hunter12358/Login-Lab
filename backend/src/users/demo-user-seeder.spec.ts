import { ConfigService } from '@nestjs/config';
import * as bcrypt from 'bcryptjs';
import type { Repository } from 'typeorm';
import { User } from '../database/entities/user.entity.js';
import { DemoUserSeeder } from './demo-user-seeder.service.js';

describe('DemoUserSeeder', () => {
  it('hashes credentials, adds only missing demo accounts, and never resets an existing password', async () => {
    const existingAdmin = {
      username: 'lab.admin',
      passwordHash: 'existing-admin-hash',
      displayName: 'Existing Admin',
    };
    const stored = new Map<string, Partial<User>>([['lab.admin', existingAdmin]]);
    const repository = {
      findOne: vi.fn(async ({ where }: { where: { username: string } }) =>
        (stored.get(where.username) as User | undefined) ?? null,
      ),
      create: vi.fn((value: Partial<User>) => value),
      save: vi.fn(async (user: Partial<User>) => {
        stored.set(user.username!, user);
        return user;
      }),
    };
    const config = { get: vi.fn(() => true) };
    const seeder = new DemoUserSeeder(
      repository as unknown as Repository<User>,
      config as unknown as ConfigService,
    );

    await seeder.onModuleInit();
    await seeder.onModuleInit();

    expect(repository.save).toHaveBeenCalledTimes(1);
    expect(stored.get('lab.admin')?.passwordHash).toBe('existing-admin-hash');
    const seededUser = stored.get('lab.user')!;
    expect(seededUser.passwordHash).not.toBe('Welcome123!');
    expect(await bcrypt.compare('Welcome123!', seededUser.passwordHash!)).toBe(true);
  });

  it('does nothing when demo seeding is disabled', async () => {
    const repository = { findOne: vi.fn(), create: vi.fn(), save: vi.fn() };
    const config = { get: vi.fn(() => false) };
    const seeder = new DemoUserSeeder(
      repository as unknown as Repository<User>,
      config as unknown as ConfigService,
    );

    await seeder.onModuleInit();
    expect(repository.findOne).not.toHaveBeenCalled();
  });

  it('refuses to seed the published demo credentials in production', async () => {
    const repository = { findOne: vi.fn(), create: vi.fn(), save: vi.fn() };
    const config = {
      get: vi.fn((key: string) =>
        key === 'DEMO_SEED_ENABLED' ? true : key === 'NODE_ENV' ? 'production' : undefined,
      ),
    };
    const seeder = new DemoUserSeeder(
      repository as unknown as Repository<User>,
      config as unknown as ConfigService,
    );

    await expect(seeder.onModuleInit()).rejects.toThrow(/disabled in production/);
    expect(repository.findOne).not.toHaveBeenCalled();
  });
});
