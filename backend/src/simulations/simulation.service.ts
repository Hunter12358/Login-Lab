import { Injectable } from '@nestjs/common';
import { SecuritySettingsService } from '../settings/security-settings.service.js';
import type { SecuritySnapshot, SimulationScenario } from './simulation.types.js';
import { AttackScenarioService } from './attack-scenario.service.js';
import { SimulationPersistenceService } from './simulation-persistence.service.js';
import { SimulationPolicyService } from './simulation-policy.service.js';

@Injectable()
export class SimulationService {
  constructor(
    private readonly scenarios: AttackScenarioService,
    private readonly policy: SimulationPolicyService,
    private readonly settingsService: SecuritySettingsService,
    private readonly persistence: SimulationPersistenceService,
  ) {}

  async compare(scenario: SimulationScenario) {
    const activeSettings = await this.settingsService.getCurrent();
    const protectedSettings: SecuritySnapshot = {
      rateLimitEnabled: activeSettings.rateLimitEnabled,
      accountLockoutEnabled: activeSettings.accountLockoutEnabled,
      suspiciousLoginDetectionEnabled: activeSettings.suspiciousLoginDetectionEnabled,
      maxFailedAttempts: activeSettings.maxFailedAttempts,
      lockoutDurationMinutes: activeSettings.lockoutDurationMinutes,
      rateLimitWindowSeconds: activeSettings.rateLimitWindowSeconds,
      maxRequestsPerWindow: activeSettings.maxRequestsPerWindow,
    };
    const baselineSettings: SecuritySnapshot = {
      ...protectedSettings,
      rateLimitEnabled: false,
      accountLockoutEnabled: false,
      suspiciousLoginDetectionEnabled: false,
    };
    const definition = this.scenarios.get(scenario);

    // Each policy.run call allocates its own failure, lockout, and rate state.
    const baseline = this.policy.run(definition, 'baseline', baselineSettings);
    const protectedRun = this.policy.run(definition, 'protected', protectedSettings);
    return this.persistence.persistComparison(scenario, [baseline, protectedRun]);
  }
}
