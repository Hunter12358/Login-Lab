import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { In, Repository, type FindOptionsWhere } from 'typeorm';
import {
  SimulationAttempt,
  SimulationComparison,
  SimulationRun,
} from '../database/entities/index.js';
import {
  presentComparison,
  presentRun,
  presentRunSummary,
} from './simulation.presenter.js';
import { SimulationHistoryQueryDto } from './dto/simulation-history-query.dto.js';

@Injectable()
export class SimulationHistoryService {
  constructor(
    @InjectRepository(SimulationComparison)
    private readonly comparisonRepository: Repository<SimulationComparison>,
    @InjectRepository(SimulationRun)
    private readonly runRepository: Repository<SimulationRun>,
    @InjectRepository(SimulationAttempt)
    private readonly attemptRepository: Repository<SimulationAttempt>,
  ) {}

  async list(query: SimulationHistoryQueryDto) {
    const where: FindOptionsWhere<SimulationComparison> = query.scenario
      ? { scenario: query.scenario }
      : {};
    const [comparisons, total] = await this.comparisonRepository.findAndCount({
      where,
      order: { createdAt: 'DESC', id: 'DESC' },
      skip: (query.page - 1) * query.limit,
      take: query.limit,
    });

    if (comparisons.length === 0) {
      return { items: [], total, page: query.page, limit: query.limit, totalPages: 0 };
    }

    const runs = await this.runRepository.find({
      where: { comparisonId: In(comparisons.map((comparison) => comparison.id)) },
    });
    const items = comparisons.map((comparison) => {
      const comparisonRuns = runs.filter((run) => run.comparisonId === comparison.id);
      return {
        id: comparison.id,
        scenario: comparison.scenario,
        createdAt: comparison.createdAt,
        baseline: presentRunSummary(comparisonRuns.find((run) => run.mode === 'baseline')),
        protected: presentRunSummary(comparisonRuns.find((run) => run.mode === 'protected')),
      };
    });

    return {
      items,
      total,
      page: query.page,
      limit: query.limit,
      totalPages: Math.ceil(total / query.limit),
    };
  }

  async get(id: string) {
    const comparison = await this.comparisonRepository.findOneBy({ id });
    if (!comparison) throw new NotFoundException('Simulation comparison was not found.');

    const runs = await this.runRepository.find({
      where: { comparisonId: id },
      order: { mode: 'ASC' },
    });
    const fullRuns = await Promise.all(
      runs.map(async (run) => {
        const attempts = await this.attemptRepository.find({
          where: { runId: run.id },
          order: { attemptNumber: 'ASC' },
        });
        return presentRun(run, attempts);
      }),
    );

    return presentComparison(comparison, fullRuns);
  }
}
