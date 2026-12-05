import { Injectable, OnModuleInit } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { SecuritySettings, User } from '../database/entities/index.js';
import { UpdateSecuritySettingsDto } from './dto/update-security-settings.dto.js';

export const DEFAULT_SECURITY_SETTINGS = {
  rateLimitEnabled: true,
  accountLockoutEnabled: true,
  suspiciousLoginDetectionEnabled: true,
  maxFailedAttempts: 5,
  lockoutDurationMinutes: 15,
  rateLimitWindowSeconds: 60,
  maxRequestsPerWindow: 10,
};

@Injectable()
export class SecuritySettingsService implements OnModuleInit {
  constructor(
    @InjectRepository(SecuritySettings)
    private readonly settingsRepository: Repository<SecuritySettings>,
    @InjectRepository(User)
    private readonly userRepository: Repository<User>,
  ) {}

  async onModuleInit(): Promise<void> {
    const existing = await this.settingsRepository.findOne({ where: {} });
    if (!existing) {
      await this.settingsRepository.save(
        this.settingsRepository.create(DEFAULT_SECURITY_SETTINGS),
      );
    }
  }

  async getCurrent(): Promise<SecuritySettings> {
    const settings = await this.settingsRepository.findOne({ where: {} });
    if (settings) return settings;

    const created = await this.settingsRepository.save(
      this.settingsRepository.create(DEFAULT_SECURITY_SETTINGS),
    );
    return created;
  }

  async update(patch: UpdateSecuritySettingsDto): Promise<SecuritySettings> {
    const current = await this.getCurrent();
    Object.assign(current, patch);
    const updated = await this.settingsRepository.save(current);

    if (patch.accountLockoutEnabled === false) {
      await this.userRepository
        .createQueryBuilder()
        .update(User)
        .set({ failedLoginCount: 0, lockedUntil: null })
        .where('lockedUntil IS NOT NULL')
        .execute();
    }

    return updated;
  }
}
