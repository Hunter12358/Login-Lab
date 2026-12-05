# LoginLab backend

NestJS REST API for LoginLab. The backend owns authentication, server-side controls, security settings, and SQLite persistence.

## Local setup

From the repository root, copy `backend/.env.example` to `backend/.env`. Replace `JWT_SECRET` with a private random value of at least 32 characters. Set `DEMO_SEED_ENABLED=true` to create the missing local demonstration accounts. Existing account passwords are never reset by seeding.

Install and start from this directory:

```powershell
npm install
npm run start:dev
```

The API uses port `3000` by default, serves routes under `/api`, and stores SQLite data at `./data/loginlab.sqlite`. From this directory that file is `backend/data/loginlab.sqlite`.

## Implemented endpoints

- `GET /api/health`
- `POST /api/auth/login`
- `GET /api/auth/me` (Bearer JWT required)
- `GET /api/settings` (Bearer JWT required)
- `PATCH /api/settings` (Bearer JWT required)
- `POST /api/lab/simulations/compare` (Bearer JWT required)
- `GET /api/lab/simulations` and `GET /api/lab/simulations/:id` (Bearer JWT required)
- `GET /api/events` (Bearer JWT required)
- `GET /api/dashboard/summary` (Bearer JWT required)

## Checks

```powershell
npm test
npm run test:e2e
npm run build
```

Unit tests live beside the source areas they cover. API integration tests live in `test/` and run with `npm run test:e2e`. Both suites use an in-memory SQLite database. Read the root README and `../docs/API_CONTRACT.md` for credentials and response details.
