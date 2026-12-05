import { Injectable, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcryptjs';
import { Repository } from 'typeorm';
import { User } from '../database/entities/user.entity.js';

const DEMO_USERS = [
  { username: 'lab.admin', displayName: 'Lab Administrator', password: 'LabAdmin!2026' },
  { username: 'lab.user', displayName: 'Lab User', password: 'Welcome123!' },
] as const;

@Injectable()
export class DemoUserSeeder implements OnModuleInit {
  constructor(
    @InjectRepository(User) private readonly users: Repository<User>,
    private readonly config: ConfigService,
  ) {}

  async onModuleInit(): Promise<void> {
    if (!this.config.get<boolean>('DEMO_SEED_ENABLED', false)) return;
    if (this.config.get<string>('NODE_ENV') === 'production') {
      throw new Error('Demo user seeding is disabled in production.');
    }

    for (const demoUser of DEMO_USERS) {
      const existing = await this.users.findOne({ where: { username: demoUser.username } });
      if (existing) continue;

      await this.users.save(
        this.users.create({
          username: demoUser.username,
          displayName: demoUser.displayName,
          passwordHash: await bcrypt.hash(demoUser.password, 12),
          failedLoginCount: 0,
          lockedUntil: null,
        }),
      );
    }
  }
}
