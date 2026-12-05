export const SIMULATION_SCENARIOS = [
  'brute_force',
  'credential_stuffing',
  'suspicious_login',
] as const;

export type SimulationScenario = (typeof SIMULATION_SCENARIOS)[number];
export type SimulationMode = 'baseline' | 'protected';
export type AttemptOutcome = 'success' | 'failure' | 'challenged' | 'blocked';
export type ProtectionName =
  | 'rate_limit'
  | 'account_lockout'
  | 'suspicious_login'
  | null;

export interface SecuritySnapshot {
  rateLimitEnabled: boolean;
  accountLockoutEnabled: boolean;
  suspiciousLoginDetectionEnabled: boolean;
  maxFailedAttempts: number;
  lockoutDurationMinutes: number;
  rateLimitWindowSeconds: number;
  maxRequestsPerWindow: number;
}

export interface ScenarioAttemptDefinition {
  username: string;
  candidatePassword: string;
  expectedPassword: string;
  suspicious?: boolean;
  deviceLabel?: string;
  locationLabel?: string;
}

export interface ScenarioDefinition {
  scenario: SimulationScenario;
  description: string;
  attempts: ScenarioAttemptDefinition[];
}

export interface SimulationAttemptResult {
  attemptNumber: number;
  attemptedAt: Date;
  username: string;
  passwordMasked: string;
  outcome: AttemptOutcome;
  protection: ProtectionName;
  reason: string;
  isApproved: boolean;
  challengeRequired: boolean;
  deviceLabel: string | null;
  locationLabel: string | null;
}

export interface SimulationRunResult {
  mode: SimulationMode;
  scenario: SimulationScenario;
  settingsSnapshot: SecuritySnapshot;
  startedAt: Date;
  finishedAt: Date;
  overallOutcome: AttemptOutcome;
  attackerSucceeded: boolean;
  attemptCount: number;
  successCount: number;
  failedCount: number;
  challengedCount: number;
  blockedCount: number;
  attempts: SimulationAttemptResult[];
}
