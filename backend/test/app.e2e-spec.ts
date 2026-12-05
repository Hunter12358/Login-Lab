import { INestApplication } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import * as bcrypt from 'bcryptjs';
import request from 'supertest';
import { DataSource, Repository } from 'typeorm';
import { AuthModule } from '../src/auth/auth.module.js';
import { LoginRateLimiterService } from '../src/auth/login-rate-limiter.service.js';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/config/configure-app.js';
import {
  LoginEvent,
  SecuritySettings,
  SimulationAttempt,
  SimulationComparison,
  SimulationRun,
  User,
} from '../src/database/entities/index.js';
import { DEFAULT_SECURITY_SETTINGS } from '../src/settings/security-settings.service.js';

const testPassword = 'LocallyOnly!Password123';

describe('LoginLab Phase 1 API', () => {
  let app: INestApplication;
  let dataSource: DataSource;
  let users: Repository<User>;
  let events: Repository<LoginEvent>;
  let settings: Repository<SecuritySettings>;
  let comparisons: Repository<SimulationComparison>;
  let runs: Repository<SimulationRun>;
  let simulationAttempts: Repository<SimulationAttempt>;
  let limiter: LoginRateLimiterService;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = moduleRef.createNestApplication();
    configureApp(app, app.get(ConfigService));
    await app.init();

    dataSource = app.get(DataSource);
    users = dataSource.getRepository(User);
    events = dataSource.getRepository(LoginEvent);
    settings = dataSource.getRepository(SecuritySettings);
    comparisons = dataSource.getRepository(SimulationComparison);
    runs = dataSource.getRepository(SimulationRun);
    simulationAttempts = dataSource.getRepository(SimulationAttempt);
    limiter = app.select(AuthModule).get(LoginRateLimiterService);
  });

  beforeEach(async () => {
    await simulationAttempts.clear();
    await runs.clear();
    await comparisons.clear();
    await events.clear();
    await users.clear();
    const activeSettings = await settings.findOne({ where: {} });
    if (activeSettings) {
      Object.assign(activeSettings, DEFAULT_SECURITY_SETTINGS);
      await settings.save(activeSettings);
    }
    limiter.clear();
  });

  afterAll(async () => {
    if (app) await app.close();
  });

  async function addUser(password = testPassword): Promise<User> {
    return users.save(
      users.create({
        username: 'lab.user',
        displayName: 'Lab User',
        passwordHash: await bcrypt.hash(password, 4),
        failedLoginCount: 0,
        lockedUntil: null,
      }),
    );
  }

  function login(username = 'lab.user', password = testPassword) {
    return request(app.getHttpServer()).post('/api/auth/login').send({ username, password });
  }

  it('returns health status and initializes default settings', async () => {
    await request(app.getHttpServer()).get('/api/health').expect(200, { status: 'ok' });
    const current = await settings.findOne({ where: {} });
    expect(current).toMatchObject(DEFAULT_SECURITY_SETTINGS);
  });

  it('hashes passwords, logs in, returns a JWT, and validates the bearer token', async () => {
    const user = await addUser();
    const result = await login().expect(201);
    expect(result.body).toMatchObject({
      tokenType: 'Bearer',
      user: { id: user.id, username: user.username, displayName: user.displayName },
    });
    expect(result.body.accessToken).toEqual(expect.any(String));
    expect(result.body.user.passwordHash).toBeUndefined();

    const stored = await users.findOneByOrFail({ id: user.id });
    expect(stored.passwordHash).not.toBe(testPassword);
    expect(await bcrypt.compare(testPassword, stored.passwordHash)).toBe(true);
    expect(stored.failedLoginCount).toBe(0);

    await request(app.getHttpServer())
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${result.body.accessToken}`)
      .expect(200, { id: user.id, username: user.username, displayName: user.displayName });
    await request(app.getHttpServer())
      .get('/api/auth/me')
      .set('Authorization', 'Bearer invalid-token')
      .expect(401);
  });

  it('uses one generic invalid-credentials response and records failures without passwords', async () => {
    await addUser();
    const wrongPassword = await login('lab.user', 'not-the-password').expect(401);
    const unknownUser = await login('missing.user', 'not-the-password').expect(401);
    expect(wrongPassword.body.message).toBe(unknownUser.body.message);
    expect(wrongPassword.body.message).toBe('Invalid username or password.');

    const storedEvents = await events.find();
    expect(storedEvents).toHaveLength(2);
    expect(storedEvents.every((event) => event.outcome === 'failure')).toBe(true);
    expect(JSON.stringify(storedEvents)).not.toContain('not-the-password');
  });

  it('locks an account at the configured threshold and rejects a correct password while locked', async () => {
    await addUser();
    const token = (await login().expect(201)).body.accessToken as string;
    const activeSettings = await settings.findOneByOrFail({});
    activeSettings.maxFailedAttempts = 2;
    activeSettings.lockoutDurationMinutes = 5;
    await settings.save(activeSettings);

    await login('lab.user', 'wrong-one').expect(401);
    await login('lab.user', 'wrong-two').expect(401);
    await login().expect(423);

    const user = await users.findOneByOrFail({ username: 'lab.user' });
    expect(user.failedLoginCount).toBe(2);
    expect(user.lockedUntil?.getTime()).toBeGreaterThan(Date.now());
    expect(await events.countBy({ eventType: 'account_lockout', outcome: 'blocked' })).toBe(2);

    const lockoutEvents = await request(app.getHttpServer())
      .get('/api/events?eventType=account_lockout&outcome=blocked&isSimulation=false')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(lockoutEvents.body.total).toBe(2);
    expect(lockoutEvents.body.items.every((event: LoginEvent) =>
      event.eventType === 'account_lockout' && event.outcome === 'blocked' && !event.isSimulation,
    )).toBe(true);

    const dashboard = await request(app.getHttpServer())
      .get('/api/dashboard/summary')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(dashboard.body.accountsCurrentlyLocked).toBe(1);
    expect(dashboard.body.failedLoginAttempts).toBe(2);
    expect(dashboard.body.blockedAttempts).toBe(2);
  });

  it('resets consecutive failed attempts after a successful login', async () => {
    await addUser();
    await login('lab.user', 'wrong-password').expect(401);
    await login().expect(201);
    const user = await users.findOneByOrFail({ username: 'lab.user' });
    expect(user.failedLoginCount).toBe(0);
    expect(user.lockedUntil).toBeNull();
  });

  it('returns 429 and persists a rate-limit event after the configured request count', async () => {
    const activeSettings = await settings.findOneByOrFail({});
    activeSettings.maxRequestsPerWindow = 2;
    activeSettings.rateLimitWindowSeconds = 60;
    await settings.save(activeSettings);

    await login('missing.user', 'wrong').expect(401);
    await login('missing.user', 'wrong').expect(401);
    await login('missing.user', 'wrong').expect(429);
    expect(await events.countBy({ eventType: 'rate_limit', outcome: 'blocked' })).toBe(1);
  });

  it('persists validated settings and requires authentication to read or change them', async () => {
    await request(app.getHttpServer()).get('/api/settings').expect(401);
    await addUser();
    const token = (await login().expect(201)).body.accessToken as string;

    await request(app.getHttpServer())
      .patch('/api/settings')
      .set('Authorization', `Bearer ${token}`)
      .send({
        maxFailedAttempts: 3,
        maxRequestsPerWindow: 1,
        rateLimitEnabled: false,
        accountLockoutEnabled: false,
      })
      .expect(200);
    await request(app.getHttpServer())
      .patch('/api/settings')
      .set('Authorization', `Bearer ${token}`)
      .send({ maxFailedAttempts: 0 })
      .expect(400);

    await login('lab.user', 'wrong-one').expect(401);
    await login('lab.user', 'wrong-two').expect(401);
    expect((await users.findOneByOrFail({ username: 'lab.user' })).failedLoginCount).toBe(0);

    const response = await request(app.getHttpServer())
      .get('/api/settings')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(response.body).toMatchObject({
      maxFailedAttempts: 3,
      maxRequestsPerWindow: 1,
      rateLimitEnabled: false,
      accountLockoutEnabled: false,
    });
    expect(await settings.findOneByOrFail({})).toMatchObject({
      maxFailedAttempts: 3,
      rateLimitEnabled: false,
      accountLockoutEnabled: false,
    });
  });

  it('compares brute-force runs independently, persists history/events, and preserves snapshots', async () => {
    const user = await addUser();
    const originalHash = user.passwordHash;
    const activeSettings = await settings.findOneByOrFail({});
    activeSettings.maxFailedAttempts = 3;
    await settings.save(activeSettings);
    const token = (await login().expect(201)).body.accessToken as string;
    const result = await request(app.getHttpServer())
      .post('/api/lab/simulations/compare')
      .set('Authorization', `Bearer ${token}`)
      .send({ scenario: 'brute_force' })
      .expect(201);

    expect(result.body.baseline.attackerSucceeded).toBe(true);
    expect(result.body.baseline.attempts.at(-1).outcome).toBe('success');
    expect(result.body.protected.attackerSucceeded).toBe(false);
    expect(result.body.protected.blockedCount).toBeGreaterThan(0);
    expect(result.body.protected.settingsSnapshot.maxFailedAttempts).toBe(3);
    expect(result.body.summary.protectedPreventedAuthentication).toBe(true);
    expect(result.body.baseline.attempts.map((attempt: SimulationAttempt) => [
      attempt.attemptNumber,
      attempt.username,
      attempt.passwordMasked,
    ])).toEqual(result.body.protected.attempts.map((attempt: SimulationAttempt) => [
      attempt.attemptNumber,
      attempt.username,
      attempt.passwordMasked,
    ]));
    expect(JSON.stringify(result.body)).not.toContain('Welcome123!');
    expect(JSON.stringify(result.body)).not.toContain('Student123!');

    const unchangedUser = await users.findOneByOrFail({ id: user.id });
    expect(unchangedUser.passwordHash).toBe(originalHash);
    expect(unchangedUser.failedLoginCount).toBe(0);
    expect(unchangedUser.lockedUntil).toBeNull();
    const attemptTotal = result.body.baseline.attemptCount + result.body.protected.attemptCount;
    expect(await simulationAttempts.count()).toBe(attemptTotal);
    expect(await events.countBy({ simulationId: result.body.id, isSimulation: true })).toBe(
      attemptTotal,
    );

    const eventPage = await request(app.getHttpServer())
      .get('/api/events?eventType=simulation&isSimulation=true')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(eventPage.body.total).toBe(attemptTotal);

    const dashboard = await request(app.getHttpServer())
      .get('/api/dashboard/summary')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(dashboard.body.totalLoginEvents).toBe(1);
    expect(dashboard.body.successfulLogins).toBe(1);
    expect(dashboard.body.simulationStatistics).toMatchObject({
      totalComparisons: 1,
      totalRuns: 2,
      totalAttempts: attemptTotal,
      successfulAttempts: 1,
      byScenario: { brute_force: 1 },
    });
    expect(dashboard.body.simulationStatistics.blockedAttempts).toBeGreaterThan(0);

    await request(app.getHttpServer())
      .patch('/api/settings')
      .set('Authorization', `Bearer ${token}`)
      .send({ maxFailedAttempts: 2 })
      .expect(200);
    const reopened = await request(app.getHttpServer())
      .get(`/api/lab/simulations/${result.body.id}`)
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(reopened.body.protected.settingsSnapshot.maxFailedAttempts).toBe(3);
    expect(reopened.body.protected.attempts).toHaveLength(result.body.protected.attemptCount);

    const history = await request(app.getHttpServer())
      .get('/api/lab/simulations?page=1&limit=10&scenario=brute_force')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(history.body.total).toBe(1);
    expect(history.body.items[0].id).toBe(result.body.id);
  });

  it('runs credential stuffing against fictional pairs and masks every tested password', async () => {
    await addUser();
    const token = (await login().expect(201)).body.accessToken as string;
    const result = await request(app.getHttpServer())
      .post('/api/lab/simulations/compare')
      .set('Authorization', `Bearer ${token}`)
      .send({ scenario: 'credential_stuffing' })
      .expect(201);

    expect(result.body.baseline.attackerSucceeded).toBe(true);
    expect(result.body.protected.attackerSucceeded).toBe(false);
    expect(result.body.protected.blockedCount).toBeGreaterThan(0);
    expect(result.body.baseline.attempts.at(-1).outcome).toBe('success');
    expect(result.body.baseline.attempts.every((attempt: SimulationAttempt) =>
      attempt.passwordMasked === '••••••••')).toBe(true);
    expect(JSON.stringify(result.body)).not.toContain('LabAdmin!2026');
    expect(JSON.stringify(result.body)).not.toContain('Welcome123!');
  });

  it('requires unapproved simulated step-up for a suspicious login without network traffic', async () => {
    const user = await addUser();
    const token = (await login().expect(201)).body.accessToken as string;
    const previousFetch = globalThis.fetch;
    const fetchMock = vi.fn();
    const result = await (async () => {
      globalThis.fetch = fetchMock as unknown as typeof fetch;
      try {
        return await request(app.getHttpServer())
          .post('/api/lab/simulations/compare')
          .set('Authorization', `Bearer ${token}`)
          .send({ scenario: 'suspicious_login' })
          .expect(201);
      } finally {
        globalThis.fetch = previousFetch;
      }
    })();

    expect(fetchMock).not.toHaveBeenCalled();
    expect(result.body.baseline.attackerSucceeded).toBe(true);
    expect(result.body.protected.overallOutcome).toBe('challenged');
    expect(result.body.protected.attempts[0]).toMatchObject({
      outcome: 'challenged',
      protection: 'suspicious_login',
      challengeRequired: true,
      isApproved: false,
      deviceLabel: 'First-time browser on simulated device A-17',
      locationLabel: 'Fictional location: North Harbor',
    });
    expect(result.body.protected.attempts[0].reason).toContain('not production-grade MFA');
    expect(await events.countBy({
      simulationId: result.body.id,
      eventType: 'simulation',
      outcome: 'challenged',
      isSimulation: true,
    })).toBe(1);
    const unchangedUser = await users.findOneByOrFail({ id: user.id });
    expect(unchangedUser.failedLoginCount).toBe(0);
    expect(unchangedUser.lockedUntil).toBeNull();
  });

  it('returns real dashboard counts and zero simulation statistics for empty history', async () => {
    await request(app.getHttpServer()).get('/api/dashboard/summary').expect(401);
    await addUser();
    const token = (await login().expect(201)).body.accessToken as string;
    const response = await request(app.getHttpServer())
      .get('/api/dashboard/summary')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);

    expect(response.body).toMatchObject({
      totalLoginEvents: 1,
      successfulLogins: 1,
      failedLoginAttempts: 0,
      blockedAttempts: 0,
      accountsCurrentlyLocked: 0,
      simulationStatistics: {
        totalComparisons: 0,
        totalRuns: 0,
        totalAttempts: 0,
        successfulAttempts: 0,
        failedAttempts: 0,
        challengedAttempts: 0,
        blockedAttempts: 0,
        byScenario: {},
        lastSimulationAt: null,
      },
    });
  });
});
