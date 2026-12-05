import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import {
  LoginEvent,
  SimulationComparison,
  SimulationRun,
  User,
} from '../database/entities/index.js';
import { SecurityModule } from '../security/security.module.js';
import { DashboardController } from './dashboard.controller.js';
import { DashboardService } from './dashboard.service.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([LoginEvent, SimulationComparison, SimulationRun, User]),
    SecurityModule,
  ],
  controllers: [DashboardController],
  providers: [DashboardService],
})
export class DashboardModule {}
