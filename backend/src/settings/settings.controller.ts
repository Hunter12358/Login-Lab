import { Body, Controller, Get, Patch, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../security/jwt-auth.guard.js';
import { UpdateSecuritySettingsDto } from './dto/update-security-settings.dto.js';
import { SecuritySettingsService } from './security-settings.service.js';

@Controller('settings')
@UseGuards(JwtAuthGuard)
export class SettingsController {
  constructor(private readonly settingsService: SecuritySettingsService) {}

  @Get()
  getSettings() {
    return this.settingsService.getCurrent();
  }

  @Patch()
  updateSettings(@Body() settings: UpdateSecuritySettingsDto) {
    return this.settingsService.update(settings);
  }
}
