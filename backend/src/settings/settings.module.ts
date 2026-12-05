import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { SecuritySettings, User } from '../database/entities/index.js';
import { SecurityModule } from '../security/security.module.js';
import { SettingsController } from './settings.controller.js';
import { SecuritySettingsService } from './security-settings.service.js';

@Module({
  imports: [TypeOrmModule.forFeature([SecuritySettings, User]), SecurityModule],
  controllers: [SettingsController],
  providers: [SecuritySettingsService],
  exports: [SecuritySettingsService],
})
export class SettingsModule {}
