import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { MoreThan, Repository } from 'typeorm';
import {
  LoginEvent,
  SimulationComparison,
  SimulationRun,
  User,
} from '../database/entities/index.js';

@Injectable()
export class DashboardService {
  constructor(
    @InjectRepository(LoginEvent)
    private readonly events: Repository<LoginEvent>,
    @InjectRepository(User)
    private readonly users: Repository<User>,
    @InjectRepository(SimulationComparison)
    private readonly comparisons: Repository<SimulationComparison>,
    @InjectRepository(SimulationRun)
    private readonly runs: Repository<SimulationRun>,
  ) {}

  async getSummary() {
    const realEvents = { isSimulation: false };
    const now = new Date();
    const [
      totalLoginEvents,
      successfulLogins,
      failedLoginAttempts,
      blockedAttempts,
      accountsCurrentlyLocked,
      recentEvents,
      totalComparisons,
      totalRuns,
      attemptCount,
      successfulAttempts,
      failedAttempts,
      challengedAttempts,
      blockedSimulationAttempts,
      byScenarioRows,
      latestComparison,
    ] = await Promise.all([
      this.events.countBy(realEvents),
      this.events.countBy({ ...realEvents, eventType: 'login', outcome: 'success' }),
      this.events.countBy({ ...realEvents, eventType: 'login', outcome: 'failure' }),
      this.events.countBy({ ...realEvents, outcome: 'blocked' }),
      this.users.countBy({ lockedUntil: MoreThan(now) }),
      this.events.find({ order: { createdAt: 'DESC', id: 'DESC' }, take: 10 }),
      this.comparisons.count(),
      this.runs.count(),
      this.runs.sum('attemptCount', {}),
      this.runs.sum('successCount', {}),
      this.runs.sum('failedCount', {}),
      this.runs.sum('challengedCount', {}),
      this.runs.sum('blockedCount', {}),
      this.comparisons
        .createQueryBuilder('comparison')
        .select('comparison.scenario', 'scenario')
        .addSelect('COUNT(*)', 'count')
        .groupBy('comparison.scenario')
        .getRawMany<{ scenario: string; count: string }>(),
      this.comparisons.find({
        select: { createdAt: true },
        order: { createdAt: 'DESC' },
        take: 1,
      }),
    ]);

    const byScenario = Object.fromEntries(
      byScenarioRows.map((row) => [row.scenario, Number(row.count)]),
    );

    return {
      totalLoginEvents,
      successfulLogins,
      failedLoginAttempts,
      blockedAttempts,
      accountsCurrentlyLocked,
      recentEvents,
      simulationStatistics: {
        totalComparisons,
        totalRuns,
        totalAttempts: attemptCount ?? 0,
        successfulAttempts: successfulAttempts ?? 0,
        failedAttempts: failedAttempts ?? 0,
        challengedAttempts: challengedAttempts ?? 0,
        blockedAttempts: blockedSimulationAttempts ?? 0,
        byScenario,
        lastSimulationAt: latestComparison[0]?.createdAt ?? null,
      },
    };
  }
}
