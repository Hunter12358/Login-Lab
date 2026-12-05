const truthy = new Set(['true', '1', 'yes']);
const falsy = new Set(['false', '0', 'no']);

function asString(value: unknown, fallback: string): string {
  if (value === undefined || value === null) return fallback;
  if (typeof value !== 'string' && typeof value !== 'number') {
    throw new Error('Environment values must be strings.');
  }
  return String(value);
}

function asBoolean(value: unknown, fallback: boolean): boolean {
  if (value === undefined || value === null || value === '') return fallback;
  if (typeof value === 'boolean') return value;
  if (typeof value !== 'string') throw new Error('Boolean environment values must be strings.');
  const normalized = value.toLowerCase();
  if (truthy.has(normalized)) return true;
  if (falsy.has(normalized)) return false;
  throw new Error('Boolean environment values must be true or false.');
}

export function validateEnvironment(config: Record<string, unknown>) {
  const nodeEnv = asString(config.NODE_ENV, 'development');
  if (!['development', 'test', 'production'].includes(nodeEnv)) {
    throw new Error('NODE_ENV must be development, test, or production.');
  }

  const jwtSecret = asString(config.JWT_SECRET, '');
  if (jwtSecret.length < 32 || jwtSecret.toLowerCase().startsWith('replace-with')) {
    throw new Error('JWT_SECRET must be a private random value of at least 32 characters.');
  }

  const port = Number(asString(config.PORT, '3000'));
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT must be an integer from 1 to 65535.');
  }

  const frontendOrigin = asString(config.FRONTEND_ORIGIN, 'http://localhost:5000');
  try {
    new URL(frontendOrigin);
  } catch {
    throw new Error('FRONTEND_ORIGIN must be a valid origin URL.');
  }

  return {
    ...config,
    NODE_ENV: nodeEnv,
    PORT: port,
    FRONTEND_ORIGIN: frontendOrigin,
    DATABASE_PATH: asString(config.DATABASE_PATH, './data/loginlab.sqlite'),
    JWT_SECRET: jwtSecret,
    JWT_EXPIRES_IN: asString(config.JWT_EXPIRES_IN, '1h'),
    DEMO_SEED_ENABLED: asBoolean(config.DEMO_SEED_ENABLED, false),
    DATABASE_SYNCHRONIZE: asBoolean(config.DATABASE_SYNCHRONIZE, nodeEnv !== 'production'),
  };
}
