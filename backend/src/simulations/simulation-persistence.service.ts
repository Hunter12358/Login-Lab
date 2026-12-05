import { Injectable } from '@nestjs/common';
import { InjectDataSource } from '@nestjs/typeorm';
import { DataSource } from 'typeorm';
import {
  LoginEvent,
  SimulationAttempt,
  SimulationComparison,
  SimulationRun,
} from '../database/entities/index.js';
import type { SimulationRunResult } from './simulation.types.js';
import { SimulationEventService } from './simulation-event.service.js';
import {
  presentComparison,
  presentRun,
  type SimulationComparisonResponse,
} from './simulation.presenter.js';

@Injectable()
export class SimulationPersistenceService {
  constructor(
    @InjectDataSource() private readonly dataSource: DataSource,
    private readonly eventService: SimulationEventService,
  ) {}

  async persistComparison(
    scenario: string,
    results: [SimulationRunResult, SimulationRunResult],
  ): Promise<SimulationComparisonResponse> {
    return this.dataSource.transaction(async (manager) => {
      const comparisonRepository = manager.getRepository(SimulationComparison);
      const runRepository = manager.getRepository(SimulationRun);
      const attemptRepository = manager.getRepository(SimulationAttempt);
      const eventRepository = manager.getRepository(LoginEvent);
      const comparison = await comparisonRepository.save(
        comparisonRepository.create({ scenario }),
      );
      const publicRuns = [];

      for (const result of results) {
        const run = await runRepository.save(
          runRepository.create({
            comparisonId: comparison.id,
            scenario: result.scenario,
            mode: result.mode,
            settingsSnapshotJson: JSON.stringify(result.settingsSnapshot),
            startedAt: result.startedAt,
            finishedAt: result.finishedAt,
            overallOutcome: result.overallOutcome,
            attackerSucceeded: result.attackerSucceeded,
            attemptCount: result.attemptCount,
            successCount: result.successCount,
            failedCount: result.failedCount,
            challengedCount: result.challengedCount,
            blockedCount: result.blockedCount,
          }),
        );

        const attempts = await attemptRepository.save(
          result.attempts.map((attempt) =>
            attemptRepository.create({ ...attempt, runId: run.id }),
          ),
        );
        const events = this.eventService
          .createEvents(comparison.id, result)
          .map((event) => eventRepository.create(event));
        await eventRepository.save(events);
        publicRuns.push(presentRun(run, attempts));
      }

      return presentComparison(comparison, publicRuns);
    });
  }
}
