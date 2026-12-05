import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, type FindOptionsWhere } from 'typeorm';
import { LoginEvent } from '../database/entities/login-event.entity.js';
import { EventQueryDto } from './dto/event-query.dto.js';

@Injectable()
export class EventsService {
  constructor(
    @InjectRepository(LoginEvent)
    private readonly events: Repository<LoginEvent>,
  ) {}

  async list(query: EventQueryDto) {
    const where: FindOptionsWhere<LoginEvent> = {};
    if (query.eventType) where.eventType = query.eventType;
    if (query.outcome) where.outcome = query.outcome;
    if (query.isSimulation !== undefined) where.isSimulation = query.isSimulation;

    const [items, total] = await this.events.findAndCount({
      where,
      order: { createdAt: 'DESC', id: 'DESC' },
      skip: (query.page - 1) * query.limit,
      take: query.limit,
    });

    return {
      items,
      total,
      page: query.page,
      limit: query.limit,
      totalPages: Math.ceil(total / query.limit),
    };
  }
}
