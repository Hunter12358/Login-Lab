import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { LoginEvent } from '../database/entities/login-event.entity.js';
import { SecurityModule } from '../security/security.module.js';
import { EventsController } from './events.controller.js';
import { EventsService } from './events.service.js';

@Module({
  imports: [TypeOrmModule.forFeature([LoginEvent]), SecurityModule],
  controllers: [EventsController],
  providers: [EventsService],
})
export class EventsModule {}
