import type { SimulationAttempt, SimulationComparison, SimulationRun } from '../database/entities/index.js';
import type { SecuritySnapshot, SimulationScenario } from './simulation.types.js';

export interface SimulationAttemptResponse {
  id: string;
  attemptNumber: number;
  attemptedAt: Date;
  username: string;
  passwordMasked: string;
  outcome: string;
  protection: string | null;
  reason: string;
  isApproved: boolean;
  challengeRequired: boolean;
  deviceLabel: string | null;
  locationLabel: string | null;
}

export interface SimulationRunResponse {
  id: string;
  mode: string;
  scenario: string;
  settingsSnapshot: SecuritySnapshot;
  startedAt: Date;
  finishedAt: Date;
  overallOutcome: string;
  attackerSucceeded: boolean;
  attemptCount: number;
  successCount: number;
  failedCount: number;
  challengedCount: number;
  blockedCount: number;
  attempts: SimulationAttemptResponse[];
}

export interface SimulationComparisonResponse {
  id: string;
  scenario: SimulationScenario;
  createdAt: Date;
  baseline: SimulationRunResponse;
  protected: SimulationRunResponse;
  summary: {
    baselineSucceeded: boolean;
    protectedSucceeded: boolean;
    protectedPreventedAuthentication: boolean;
    outcomeChanged: boolean;
    verdict: string;
  };
}

export function presentRun(run: SimulationRun, attempts: SimulationAttempt[]): SimulationRunResponse {
  return {
    id: run.id,
    mode: run.mode,
    scenario: run.scenario,
    settingsSnapshot: JSON.parse(run.settingsSnapshotJson) as SecuritySnapshot,
    startedAt: run.startedAt,
    finishedAt: run.finishedAt,
    overallOutcome: run.overallOutcome,
    attackerSucceeded: run.attackerSucceeded,
    attemptCount: run.attemptCount,
    successCount: run.successCount,
    failedCount: run.failedCount,
    challengedCount: run.challengedCount,
    blockedCount: run.blockedCount,
    attempts: attempts.map((attempt) => ({
      id: attempt.id,
      attemptNumber: attempt.attemptNumber,
      attemptedAt: attempt.attemptedAt,
      username: attempt.username,
      passwordMasked: attempt.passwordMasked,
      outcome: attempt.outcome,
      protection: attempt.protection,
      reason: attempt.reason,
      isApproved: attempt.isApproved,
      challengeRequired: attempt.challengeRequired,
      deviceLabel: attempt.deviceLabel,
      locationLabel: attempt.locationLabel,
    })),
  };
}

export function presentComparison(
  comparison: SimulationComparison,
  runs: SimulationRunResponse[],
): SimulationComparisonResponse {
  const baseline = runs.find((run) => run.mode === 'baseline');
  const protectedRun = runs.find((run) => run.mode === 'protected');
  if (!baseline || !protectedRun) throw new Error('Simulation comparison is incomplete.');

  const protectedPreventedAuthentication =
    baseline.attackerSucceeded && !protectedRun.attackerSucceeded;
  let verdict = 'Both runs had the same authentication outcome.';
  if (protectedPreventedAuthentication && protectedRun.overallOutcome === 'challenged') {
    verdict = 'Protected run requires simulated step-up verification; access remains unapproved.';
  } else if (protectedPreventedAuthentication) {
    verdict = 'Protected run prevented the simulated attacker from authenticating.';
  } else if (baseline.attackerSucceeded && protectedRun.attackerSucceeded) {
    verdict = 'The configured protections did not prevent this predefined sequence.';
  }

  return {
    id: comparison.id,
    scenario: comparison.scenario as SimulationScenario,
    createdAt: comparison.createdAt,
    baseline,
    protected: protectedRun,
    summary: {
      baselineSucceeded: baseline.attackerSucceeded,
      protectedSucceeded: protectedRun.attackerSucceeded,
      protectedPreventedAuthentication,
      outcomeChanged: baseline.overallOutcome !== protectedRun.overallOutcome,
      verdict,
    },
  };
}

export function presentRunSummary(run: SimulationRun | undefined) {
  if (!run) return null;
  return {
    id: run.id,
    overallOutcome: run.overallOutcome,
    attackerSucceeded: run.attackerSucceeded,
    attemptCount: run.attemptCount,
    successCount: run.successCount,
    failedCount: run.failedCount,
    challengedCount: run.challengedCount,
    blockedCount: run.blockedCount,
    startedAt: run.startedAt,
    finishedAt: run.finishedAt,
  };
}
