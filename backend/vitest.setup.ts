process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'loginlab-test-secret-that-is-long-enough-for-hmac';
process.env.JWT_EXPIRES_IN = '1h';
process.env.DATABASE_PATH = ':memory:';
process.env.DATABASE_SYNCHRONIZE = 'true';
process.env.DEMO_SEED_ENABLED = 'false';
process.env.FRONTEND_ORIGIN = 'http://localhost:5000';
