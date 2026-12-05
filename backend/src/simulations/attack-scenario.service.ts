import { Injectable, NotFoundException } from '@nestjs/common';
import type {
  ScenarioAttemptDefinition,
  ScenarioDefinition,
  SimulationScenario,
} from './simulation.types.js';

const LAB_ADMIN_PASSWORD = 'LabAdmin!2026';
const LAB_USER_PASSWORD = 'Welcome123!';

const bruteForcePasswords = [
  'password',
  'Password1',
  '12345678',
  'qwerty123',
  'letmein',
  'Welcome1',
  'Summer2024',
  'admin123',
  'iloveyou',
  'football',
  'monkey123',
  'changeme',
  'LoginLab1!',
  'passw0rd',
  'October!2025',
  'trustno1',
  'abc12345',
  'winter2024',
  'P@ssword',
  'Student123!',
] as const;

const credentialPairs = [
  ['lab.user', '123456'],
  ['lab.admin', 'password'],
  ['lab.user', 'qwerty123'],
  ['lab.admin', 'admin123'],
  ['lab.user', 'Summer2025!'],
  ['lab.user', 'letmein'],
  ['lab.admin', 'Welcome123!'],
  ['lab.user', 'Password1!'],
  ['lab.user', 'Winter2024!'],
  ['lab.user', 'Welcome2024!'],
  ['lab.user', LAB_USER_PASSWORD],
] as const;

function targetPassword(username: string): string {
  return username === 'lab.admin' ? LAB_ADMIN_PASSWORD : LAB_USER_PASSWORD;
}

@Injectable()
export class AttackScenarioService {
  get(scenario: SimulationScenario): ScenarioDefinition {
    const definition = this.definitions().find((candidate) => candidate.scenario === scenario);
    if (!definition) throw new NotFoundException('Unknown simulation scenario.');
    return definition;
  }

  private definitions(): ScenarioDefinition[] {
    const bruteForceAttempts: ScenarioAttemptDefinition[] = [
      ...bruteForcePasswords.map((candidatePassword) => ({
        username: 'lab.user',
        candidatePassword,
        expectedPassword: LAB_USER_PASSWORD,
      })),
      {
        username: 'lab.user',
        candidatePassword: LAB_USER_PASSWORD,
        expectedPassword: LAB_USER_PASSWORD,
      },
    ];

    const stuffingAttempts: ScenarioAttemptDefinition[] = credentialPairs.map(
      ([username, candidatePassword]) => ({
        username,
        candidatePassword,
        expectedPassword: targetPassword(username),
      }),
    );

    return [
      {
        scenario: 'brute_force',
        description: 'A fixed password-guessing sequence against an isolated lab.user account.',
        attempts: bruteForceAttempts,
      },
      {
        scenario: 'credential_stuffing',
        description: 'A fictional reused-credential list tested only against isolated lab accounts.',
        attempts: stuffingAttempts,
      },
      {
        scenario: 'suspicious_login',
        description: 'A valid lab credential from an unfamiliar fictional device and location.',
        attempts: [
          {
            username: 'lab.user',
            candidatePassword: LAB_USER_PASSWORD,
            expectedPassword: LAB_USER_PASSWORD,
            suspicious: true,
            deviceLabel: 'First-time browser on simulated device A-17',
            locationLabel: 'Fictional location: North Harbor',
          },
        ],
      },
    ];
  }
}
