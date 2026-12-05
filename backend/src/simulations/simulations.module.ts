import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import {
  LoginEvent,
  SimulationAttempt,
  SimulationComparison,
  SimulationRun,
} from '../database/entities/index.js'; 
import { SecurityModule } from '../security/security.module.js';
import { SettingsModule } from '../settings/settings.module.js';
import { AttackScenarioService } from './attack-scenario.service.js';
import { SimulationController } from './simulation.controller.js';
import { SimulationEventService } from './simulation-event.service.js';
import { SimulationHistoryService } from './simulation-history.service.js';
import { SimulationPersistenceService } from './simulation-persistence.service.js';
import { SimulationPolicyService } from './simulation-policy.service.js';
import { SimulationService } from './simulation.service.js';

@Module({
  imports: [
    TypeOrmModule.forFeature([
      LoginEvent,
      SimulationAttempt,
      SimulationComparison,
      SimulationRun,
    ]),
    SecurityModule,
    SettingsModule,
  ],
  controllers: [SimulationController],
  providers: [
    AttackScenarioService,
    SimulationEventService,
    SimulationHistoryService,
    SimulationPersistenceService,
    SimulationPolicyService,
    SimulationService,
  ],
})
export class SimulationsModule {}
