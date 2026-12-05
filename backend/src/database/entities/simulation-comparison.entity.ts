import { CreateDateColumn, Entity, PrimaryGeneratedColumn, Column } from 'typeorm';

@Entity({ name: 'simulation_comparisons' })
export class SimulationComparison {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 40 })
  scenario!: string;

  @CreateDateColumn({ type: 'datetime' })
  createdAt!: Date;
}
