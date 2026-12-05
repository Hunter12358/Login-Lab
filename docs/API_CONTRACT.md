# LoginLab API Contract

This document describes the Phase 1 and Phase 2 API currently implemented by the local NestJS backend. All routes use the `/api` prefix and JSON request/response bodies. Protected routes require `Authorization: Bearer <token>`.

## General behavior

- Errors use `{ "statusCode": number, "message": string | string[], "error": string, "path": string }`.
- Request bodies and query values are validated. Unknown body fields are rejected.
- UUIDs identify persisted records. Timestamps are ISO 8601 values.
- List routes use bounded pagination and sort newest first; equal timestamps are ordered by descending record ID.
- Passwords and password hashes are never returned. Login event reasons do not include credential values.

## Health

| Method | Path | Access | Response |
| --- | --- | --- | --- |
| GET | `/api/health` | Public | `{ "status": "ok" }` |

## Authentication

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| POST | `/api/auth/login` | Public | Authenticate, apply saved rate-limit and lockout settings, record the outcome, and issue a JWT. |
| GET | `/api/auth/me` | Bearer token | Return the authenticated user's public profile. |

Login request: `{ "username": "...", "password": "..." }`.

Successful login returns HTTP 201 with `{ "accessToken": "...", "tokenType": "Bearer", "user": { "id": "...", "username": "...", "displayName": "..." } }`. Unknown usernames and incorrect passwords return the same generic HTTP 401 response. Active account lockout returns HTTP 423. Rate limiting returns HTTP 429.

Rate limits are tracked in process memory by the direct client IP. Proxy forwarding headers are not trusted. Counters reset when the backend restarts; this is intended for the single-process local application.

## Security settings

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| GET | `/api/settings` | Bearer token | Read active settings. |
| PATCH | `/api/settings` | Bearer token | Validate and save settings for future authentication and protected simulation runs. |

Fields: `rateLimitEnabled`, `accountLockoutEnabled`, `suspiciousLoginDetectionEnabled`, `maxFailedAttempts`, `lockoutDurationMinutes`, `rateLimitWindowSeconds`, and `maxRequestsPerWindow`.

Defaults: all three controls enabled, 5 failed attempts, 15 lockout minutes, a 60-second rate window, and 10 requests per window. Validation bounds: 1-20 failed attempts, 1-1440 lockout minutes, 1-3600 window seconds, and 1-1000 requests per window. Disabling account lockout clears active locks and consecutive failure counts. In Phase 2, suspicious-login detection applies to the simulated suspicious-login scenario; it is not a production MFA system.

## Simulations and history

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| POST | `/api/lab/simulations/compare` | Bearer token | Execute and persist baseline and protected runs for one scenario. |
| GET | `/api/lab/simulations` | Bearer token | List comparison history. |
| GET | `/api/lab/simulations/:id` | Bearer token | Reopen a comparison and its ordered attempt timelines. |

Compare request: `{ "scenario": "brute_force" }`. Supported scenarios are `brute_force`, `credential_stuffing`, and `suspicious_login`.

The compare response contains a UUID `id`, scenario, creation time, `baseline`, `protected`, and a comparison `summary`. Each run contains its own ID, mode, start/finish times, immutable `settingsSnapshot`, overall outcome, success/failure/challenge/block counts, and chronological attempts. Attempt results include the attempt number, timestamp, target username, fixed masked password display, outcome, protection, reason, approval/challenge state, and optional fictional device/location labels.

Baseline runs disable rate limiting, account lockout, and suspicious-login detection. Protected runs use the settings stored at the time the comparison begins. Each run has independent in-memory policy state. Scenario credentials exist only as local fixtures; the engine does not call authentication services, inspect or modify real user rows, or make network requests. Simulation events never store plaintext credentials.

History query parameters: optional `scenario`, `page` (default 1), and `limit` (default 20, maximum 100). A history list contains run summaries without attempt details; use `GET /:id` to reopen the full result.

For suspicious login, the baseline accepts its valid fictional credential. If the protected setting is enabled, the result is `challenged`, `challengeRequired` is true, and `isApproved` is false. This is simulated step-up verification, not production-grade MFA.

## Event logs

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| GET | `/api/events` | Bearer token | List real and simulated security events. |

Supported query parameters: `eventType`, `outcome` (`success`, `failure`, `challenged`, or `blocked`), `isSimulation` (`true` or `false`), `page` (default 1), and `limit` (default 50, maximum 100). Results are ordered newest first and include `simulationId` for simulated activity. Simulation attempts use event type `simulation`, `isSimulation: true`, and source labels that identify scenario and run mode.

## Dashboard summary

| Method | Path | Access | Purpose |
| --- | --- | --- | --- |
| GET | `/api/dashboard/summary` | Bearer token | Return database-backed authentication and simulation aggregates. |

The response includes total real security events, successful logins, failed credential attempts, blocked real attempts, currently locked accounts, the ten most recent events, and `simulationStatistics` with comparison/run/attempt totals, outcomes, per-scenario counts, and the latest run time. Empty history returns zero counts, an empty `byScenario` object, and `lastSimulationAt: null`.

## Local configuration notes

Set `JWT_SECRET` to a private random string of at least 32 characters. `DEMO_SEED_ENABLED=true` creates missing local demo accounts in development and is rejected in production. SQLite schema synchronization runs only outside production; production migrations are not configured in this educational project.

## Flutter Web client

The local Flutter Web client uses these routes directly and does not add or change API endpoints. It keeps the bearer token in memory, sends it in the `Authorization` header on protected requests, and requires a new sign-in after a page reload. When a protected request returns HTTP 401, the client clears the token and redirects to sign-in. Other API errors are shown with a retry action where the page can be retried; network failures and malformed JSON have separate readable messages. Configure the API base URL with Flutter's `LOGINLAB_API_BASE_URL` compile-time setting; the default is `http://localhost:3000/api`. The default development origin is `http://localhost:5000`, matching the backend CORS setting. Dashboard charts use only `simulationStatistics` returned by the dashboard endpoint; an empty response is shown as an empty state. The event type for account lockout records is `account_lockout`.
