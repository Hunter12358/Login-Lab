import {
  Column,
  Entity,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

@Entity({ name: 'security_settings' })
export class SecuritySettings {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'boolean', default: true })
  rateLimitEnabled!: boolean;

  @Column({ type: 'boolean', default: true })
  accountLockoutEnabled!: boolean;

  @Column({ type: 'boolean', default: true })
  suspiciousLoginDetectionEnabled!: boolean;

  @Column({ type: 'integer', default: 5 })
  maxFailedAttempts!: number;

  @Column({ type: 'integer', default: 15 })
  lockoutDurationMinutes!: number;

  @Column({ type: 'integer', default: 60 })
  rateLimitWindowSeconds!: number;

  @Column({ type: 'integer', default: 10 })
  maxRequestsPerWindow!: number;

  @UpdateDateColumn({ type: 'datetime' })
  updatedAt!: Date;
}
