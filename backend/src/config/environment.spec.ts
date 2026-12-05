import { validateEnvironment } from './environment.js';

describe('validateEnvironment', () => {
  it('rejects a missing or placeholder JWT secret at startup', () => {
    expect(() => validateEnvironment({ JWT_SECRET: '' })).toThrow(/JWT_SECRET/);
    expect(() =>
      validateEnvironment({ JWT_SECRET: 'replace-with-a-long-random-local-development-secret' }),
    ).toThrow(/JWT_SECRET/);
  });

  it('accepts a sufficiently long private secret and applies local defaults', () => {
    const result = validateEnvironment({
      JWT_SECRET: 'a-private-test-secret-with-at-least-thirty-two-characters',
    });
    expect(result.NODE_ENV).toBe('development');
    expect(result.DATABASE_PATH).toBe('./data/loginlab.sqlite');
    expect(result.DEMO_SEED_ENABLED).toBe(false);
    expect(result.DATABASE_SYNCHRONIZE).toBe(true);
  });
});
