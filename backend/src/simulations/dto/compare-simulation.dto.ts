import { IsIn } from 'class-validator';
import { SIMULATION_SCENARIOS, type SimulationScenario } from '../simulation.types.js';

export class CompareSimulationDto {
  @IsIn(SIMULATION_SCENARIOS)
  scenario!: SimulationScenario;
}
