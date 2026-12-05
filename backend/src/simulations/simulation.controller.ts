import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../security/jwt-auth.guard.js';
import { CompareSimulationDto } from './dto/compare-simulation.dto.js';
import { SimulationHistoryQueryDto } from './dto/simulation-history-query.dto.js';
import { SimulationHistoryService } from './simulation-history.service.js';
import { SimulationService } from './simulation.service.js';

@Controller('lab/simulations')
@UseGuards(JwtAuthGuard)
export class SimulationController {
  constructor(
    private readonly simulationService: SimulationService,
    private readonly historyService: SimulationHistoryService,
  ) {}

  @Post('compare')
  compare(@Body() body: CompareSimulationDto) {
    return this.simulationService.compare(body.scenario);
  }

  @Get()
  list(@Query() query: SimulationHistoryQueryDto) {
    return this.historyService.list(query);
  }

  @Get(':id')
  get(@Param('id', new ParseUUIDPipe()) id: string) {
    return this.historyService.get(id);
  }
}
