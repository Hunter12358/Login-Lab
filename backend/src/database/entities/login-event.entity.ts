import { CreateDateColumn, Column, Entity, PrimaryGeneratedColumn } from 'typeorm';

@Entity({ name: 'login_events' })
export class LoginEvent {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 64 })
  username!: string;

  @Column({ type: 'varchar', length: 40 })
  eventType!: string;

  @Column({ type: 'varchar', length: 24 })
  outcome!: string;

  @Column({ type: 'varchar', length: 255 })
  reason!: string;

  @Column({ type: 'varchar', length: 120, default: 'api' })
  sourceLabel!: string;

  @Column({ type: 'varchar', length: 45, nullable: true, default: null })
  ipAddress!: string | null;

  @Column({ type: 'boolean', default: false })
  isSimulation!: boolean;

  @Column({ type: 'varchar', length: 36, nullable: true, default: null })
  simulationId!: string | null;

  @CreateDateColumn({ type: 'datetime' })
  createdAt!: Date;
}
