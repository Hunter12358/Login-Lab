import { Injectable } from '@nestjs/common';
import type {
  AttemptOutcome,
  ProtectionName,
  ScenarioDefinition,
  SecuritySnapshot,
  SimulationAttemptResult,
  SimulationMode,
  SimulationRunResult,
} from './simulation.types.js';

const MASKED_PASSWORD = '••••••••';
const ATTEMPT_INTERVAL_MS = 5;

@Injectable()
export class SimulationPolicyService {
  run(
    definition: ScenarioDefinition,
    mode: SimulationMode,
    settingsSnapshot: SecuritySnapshot,
  ): SimulationRunResult {
    // These maps are intentionally created for every run. Simulation attempts
    // never call AuthService or read or update real User rows.
    const failuresByAccount = new Map<string, number>();
    const lockedUntilByAccount = new Map<string, number>();
    const requestTimes: number[] = [];
    const startedAt = new Date();
    const attempts: SimulationAttemptResult[] = [];

    definition.attempts.forEach((attempt, index) => {
      const attemptedAt = new Date(startedAt.getTime() + index * ATTEMPT_INTERVAL_MS);
      let outcome: AttemptOutcome;
      let protection: ProtectionName = null;
      let reason: string;
      let isApproved = false;
      let challengeRequired = false;

      if (
        settingsSnapshot.rateLimitEnabled &&
        this.isRateLimited(requestTimes, attemptedAt.getTime(), settingsSnapshot)
      ) {
        outcome = 'blocked';
        protection = 'rate_limit';
        reason = 'The simulated source exceeded the configured authentication request limit.';
      } else {
        const activeLockUntil = lockedUntilByAccount.get(attempt.username) ?? 0;
        if (settingsSnapshot.accountLockoutEnabled && activeLockUntil > attemptedAt.getTime()) {
          outcome = 'blocked';
          protection = 'account_lockout';
          reason = 'The isolated demonstration account is temporarily locked.';
        } else if (attempt.candidatePassword !== attempt.expectedPassword) {
          outcome = 'failure';
          reason = 'The password did not match the isolated demonstration account.';

          if (settingsSnapshot.accountLockoutEnabled) {
            const failures = (failuresByAccount.get(attempt.username) ?? 0) + 1;
            failuresByAccount.set(attempt.username, failures);
            if (failures >= settingsSnapshot.maxFailedAttempts) {
              lockedUntilByAccount.set(
                attempt.username,
                attemptedAt.getTime() + settingsSnapshot.lockoutDurationMinutes * 60_000,
              );
              protection = 'account_lockout';
              reason = 'The password failed and the configured account lockout was activated.';
            }
          }
        } else if (
          attempt.suspicious &&
          settingsSnapshot.suspiciousLoginDetectionEnabled
        ) {
          outcome = 'challenged';
          protection = 'suspicious_login';
          challengeRequired = true;
          reason =
            'Simulated step-up verification is required; this login remains unapproved. This is not production-grade MFA.';
        } else {
          outcome = 'success';
          isApproved = true;
          reason = 'The isolated demonstration credentials were accepted.';
        }
      }

      attempts.push({
        attemptNumber: index + 1,
        attemptedAt,
        username: attempt.username,
        passwordMasked: MASKED_PASSWORD,
        outcome,
        protection,
        reason,
        isApproved,
        challengeRequired,
        deviceLabel: attempt.deviceLabel ?? null,
        locationLabel: attempt.locationLabel ?? null,
      });
    });

    const successCount = attempts.filter((attempt) => attempt.outcome === 'success').length;
    const failedCount = attempts.filter((attempt) => attempt.outcome === 'failure').length;
    const challengedCount = attempts.filter((attempt) => attempt.outcome === 'challenged').length;
    const blockedCount = attempts.filter((attempt) => attempt.outcome === 'blocked').length;
    const lastAttemptAt = attempts.at(-1)?.attemptedAt.getTime() ?? startedAt.getTime();
    const finishedAt = new Date(Math.max(Date.now(), lastAttemptAt + 1));

    let overallOutcome: AttemptOutcome = 'failure';
    if (successCount > 0) overallOutcome = 'success';
    else if (challengedCount > 0) overallOutcome = 'challenged';
    else if (blockedCount > 0) overallOutcome = 'blocked';

    return {
      mode,
      scenario: definition.scenario,
      settingsSnapshot: { ...settingsSnapshot },
      startedAt,
      finishedAt,
      overallOutcome,
      attackerSucceeded: successCount > 0,
      attemptCount: attempts.length,
      successCount,
      failedCount,
      challengedCount,
      blockedCount,
      attempts,
    };
  }

  private isRateLimited(
    requestTimes: number[],
    currentTime: number,
    settings: SecuritySnapshot,
  ): boolean {
    const cutoff = currentTime - settings.rateLimitWindowSeconds * 1000;
    while (requestTimes.length > 0 && requestTimes[0]! <= cutoff) requestTimes.shift();

    if (requestTimes.length >= settings.maxRequestsPerWindow) return true;
    requestTimes.push(currentTime);
    return false;
  }
}
