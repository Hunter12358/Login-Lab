import {
  HttpException,
  HttpStatus,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcryptjs';
import { Repository } from 'typeorm';
import { LoginEvent, User } from '../database/entities/index.js';
import { SecuritySettingsService } from '../settings/security-settings.service.js';
import type { AuthenticatedUser } from '../security/jwt-auth.guard.js';
import { LoginRateLimiterService } from './login-rate-limiter.service.js';
import { LoginDto } from './dto/login.dto.js';

interface LoginContext {
  ipAddress: string | null;
  sourceLabel: string;
}

export interface PublicUser {
  id: string;
  username: string;
  displayName: string;
}

export interface LoginResponse {
  accessToken: string;
  tokenType: 'Bearer';
  user: PublicUser;
}

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User)
    private readonly users: Repository<User>,
    @InjectRepository(LoginEvent)
    private readonly events: Repository<LoginEvent>,
    private readonly settingsService: SecuritySettingsService,
    private readonly limiter: LoginRateLimiterService,
    private readonly jwtService: JwtService,
  ) {}

  async login(dto: LoginDto, context: LoginContext): Promise<LoginResponse> {
    const username = dto.username;
    const settings = await this.settingsService.getCurrent();

    if (
      settings.rateLimitEnabled &&
      !this.limiter.consume(
        context.ipAddress ?? 'unknown',
        settings.rateLimitWindowSeconds,
        settings.maxRequestsPerWindow,
      )
    ) {
      await this.recordEvent({
        username,
        eventType: 'rate_limit',
        outcome: 'blocked',
        reason: 'Authentication request limit exceeded.',
        context,
      });
      throw new HttpException(
        'Too many login attempts. Try again later.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const user = await this.users.findOne({ where: { username } });
    if (!user) {
      await this.recordInvalidLogin(username, context);
      throw new UnauthorizedException('Invalid username or password.');
    }

    const now = new Date();
    if (
      settings.accountLockoutEnabled &&
      user.lockedUntil &&
      user.lockedUntil.getTime() > now.getTime()
    ) {
      await this.recordEvent({
        username,
        eventType: 'account_lockout',
        outcome: 'blocked',
        reason: 'Login rejected while the account lockout is active.',
        context,
      });
      throw new HttpException('Account is temporarily locked. Try again later.', HttpStatus.LOCKED);
    }

    if (user.lockedUntil && user.lockedUntil.getTime() <= now.getTime()) {
      user.failedLoginCount = 0;
      user.lockedUntil = null;
    }

    const passwordMatches = await bcrypt.compare(dto.password, user.passwordHash);
    if (!passwordMatches) {
      let newlyLocked = false;
      if (settings.accountLockoutEnabled) {
        user.failedLoginCount += 1;
        if (user.failedLoginCount >= settings.maxFailedAttempts) {
          user.lockedUntil = new Date(
            now.getTime() + settings.lockoutDurationMinutes * 60_000,
          );
          newlyLocked = true;
        }
      } else {
        user.failedLoginCount = 0;
        user.lockedUntil = null;
      }
      await this.users.save(user);
      await this.recordInvalidLogin(username, context);
      if (newlyLocked) {
        await this.recordEvent({
          username,
          eventType: 'account_lockout',
          outcome: 'blocked',
          reason: `Account locked for ${settings.lockoutDurationMinutes} minutes after consecutive failed logins.`,
          context,
        });
      }
      throw new UnauthorizedException('Invalid username or password.');
    }

    user.failedLoginCount = 0;
    user.lockedUntil = null;
    await this.users.save(user);
    await this.recordEvent({
      username,
      eventType: 'login',
      outcome: 'success',
      reason: 'Credentials accepted.',
      context,
    });

    const publicUser = this.toPublicUser(user);
    const accessToken = await this.jwtService.signAsync({
      sub: publicUser.id,
      username: publicUser.username,
    });

    return { accessToken, tokenType: 'Bearer', user: publicUser };
  }

  async getProfile(user: AuthenticatedUser): Promise<PublicUser> {
    const account = await this.users.findOne({ where: { id: user.sub } });
    if (!account) throw new UnauthorizedException('The authenticated account no longer exists.');
    return this.toPublicUser(account);
  }

  private async recordInvalidLogin(username: string, context: LoginContext): Promise<void> {
    await this.recordEvent({
      username,
      eventType: 'login',
      outcome: 'failure',
      reason: 'Invalid username or password.',
      context,
    });
  }

  private async recordEvent(input: {
    username: string;
    eventType: string;
    outcome: string;
    reason: string;
    context: LoginContext;
  }): Promise<void> {
    await this.events.save(
      this.events.create({
        username: input.username.slice(0, 64),
        eventType: input.eventType,
        outcome: input.outcome,
        reason: input.reason,
        sourceLabel: input.context.sourceLabel.slice(0, 120),
        ipAddress: input.context.ipAddress,
        isSimulation: false,
      }),
    );
  }

  private toPublicUser(user: User): PublicUser {
    return { id: user.id, username: user.username, displayName: user.displayName };
  }
}
