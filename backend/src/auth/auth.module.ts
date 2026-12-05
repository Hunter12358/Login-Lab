import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { LoginEvent, User } from '../database/entities/index.js';
import { SecurityModule } from '../security/security.module.js';
import { SettingsModule } from '../settings/settings.module.js';
import { AuthController } from './auth.controller.js';
import { AuthService } from './auth.service.js';
import { LoginRateLimiterService } from './login-rate-limiter.service.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([User, LoginEvent]),
    SecurityModule,
    SettingsModule,
  ],
  controllers: [AuthController],
  providers: [AuthService, LoginRateLimiterService],
  exports: [LoginRateLimiterService],
})
export class AuthModule {}
