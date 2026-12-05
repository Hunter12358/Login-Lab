import { Body, Controller, Get, Post, Req, UseGuards } from '@nestjs/common';
import type { AuthenticatedRequest } from '../security/jwt-auth.guard.js';
import { JwtAuthGuard } from '../security/jwt-auth.guard.js';
import { AuthService } from './auth.service.js';
import { LoginDto } from './dto/login.dto.js';

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('login')
  login(@Body() body: LoginDto, @Req() request: AuthenticatedRequest) {
    return this.authService.login(body, {
      ipAddress: request.ip || request.socket.remoteAddress || null,
      sourceLabel: 'api',
    });
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  me(@Req() request: AuthenticatedRequest) {
    return this.authService.getProfile(request.user);
  }
}
