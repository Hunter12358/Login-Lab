import { Column, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';

@Entity({ name: 'simulation_runs' })
@Index(['comparisonId', 'mode'], { unique: true })
export class SimulationRun {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 36 })
  comparisonId!: string;

  @Column({ type: 'varchar', length: 40 })
  scenario!: string;

  @Column({ type: 'varchar', length: 16 })
  mode!: string;

  @Column({ type: 'text' })
  settingsSnapshotJson!: string;

  @Column({ type: 'datetime' })
  startedAt!: Date;

  @Column({ type: 'datetime' })
  finishedAt!: Date;

  @Column({ type: 'varchar', length: 16 })
  overallOutcome!: string;

  @Column({ type: 'boolean', default: false })
  attackerSucceeded!: boolean;

  @Column({ type: 'integer', default: 0 })
  attemptCount!: number;

  @Column({ type: 'integer', default: 0 })
  successCount!: number;

  @Column({ type: 'integer', default: 0 })
  failedCount!: number;

  @Column({ type: 'integer', default: 0 })
  challengedCount!: number;

  @Column({ type: 'integer', default: 0 })
  blockedCount!: number;
}
