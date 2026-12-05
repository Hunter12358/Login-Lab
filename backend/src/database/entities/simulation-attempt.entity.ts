import { Column, Entity, Index, PrimaryGeneratedColumn } from 'typeorm';

@Entity({ name: 'simulation_attempts' })
@Index(['runId', 'attemptNumber'], { unique: true })
export class SimulationAttempt {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 36 })
  runId!: string;

  @Column({ type: 'integer' })
  attemptNumber!: number;

  @Column({ type: 'datetime' })
  attemptedAt!: Date;

  @Column({ type: 'varchar', length: 64 })
  username!: string;

  @Column({ type: 'varchar', length: 16 })
  passwordMasked!: string;

  @Column({ type: 'varchar', length: 16 })
  outcome!: string;

  @Column({ type: 'varchar', length: 24, nullable: true, default: null })
  protection!: string | null;

  @Column({ type: 'varchar', length: 255 })
  reason!: string;

  @Column({ type: 'boolean', default: false })
  isApproved!: boolean;

  @Column({ type: 'boolean', default: false })
  challengeRequired!: boolean;

  @Column({ type: 'varchar', length: 120, nullable: true, default: null })
  deviceLabel!: string | null;

  @Column({ type: 'varchar', length: 120, nullable: true, default: null })
  locationLabel!: string | null;
}
