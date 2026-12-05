import { Injectable } from '@nestjs/common';
import type { LoginEvent } from '../database/entities/login-event.entity.js';
import type { SimulationRunResult } from './simulation.types.js';

@Injectable()
export class SimulationEventService {
  createEvents(
    comparisonId: string,
    run: SimulationRunResult,
  ): Partial<LoginEvent>[] {
    return run.attempts.map((attempt) => ({
      username: attempt.username,
      eventType: 'simulation',
      outcome: attempt.outcome,
      reason: attempt.reason,
      sourceLabel: `simulation:${run.scenario}:${run.mode}`,
      ipAddress: null,
      isSimulation: true,
      simulationId: comparisonId,
    }));
  }
}
