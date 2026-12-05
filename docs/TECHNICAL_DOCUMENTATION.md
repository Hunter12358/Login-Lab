# LoginLab Technical Documentation

## System overview

LoginLab is a local educational authentication-security simulator. Flutter Web is the client; NestJS owns authentication, validation, security settings, event creation, simulation execution, and persistence. The application is not production identity software.

```text
Chrome / Flutter Web
       │ JSON REST, Bearer JWT
       ▼
NestJS API (/api)
  ├─ auth and security settings
  ├─ isolated simulation policy
  ├─ events, history, dashboard
  └─ TypeORM
       │
       ▼
    SQLite file
```

No Docker, Firebase, paid API, cloud account, or external attack target is required.

## Frontend architecture

- `frontend/lib/app/login_lab_app.dart` configures the Material theme, common components, and GoRouter routes.
- `frontend/lib/features/` contains sign-in, app shell/navigation, dashboard, attack lab, settings, event logs, and history screens.
- `frontend/lib/core/api/api_client.dart` centralizes HTTP requests, API base URL, Bearer headers, response decoding, and readable API errors.
- `frontend/lib/core/models/api_models.dart` parses typed view models.
- `frontend/lib/core/state/providers.dart` holds Riverpod auth state and API-backed async providers.
- `fl_chart` charts only dashboard aggregates returned by the backend. Empty data is shown as an empty state.
- JWTs live in memory in the browser and are cleared on reload or HTTP 401. No local storage token persistence is configured.

## Backend architecture

NestJS starts in `backend/src/main.ts`. `configureApp` applies `/api`, configured-origin CORS, Helmet, the global class-validator pipe, and a common exception filter. Controllers define route boundaries; services implement authentication, settings, simulation, persistence, event, history, and aggregate behavior. The JWT guard verifies protected routes server-side. API routes and DTOs are detailed in [API_CONTRACT.md](API_CONTRACT.md).

## Database structure

SQLite persists in `backend/data/loginlab.sqlite` by default; `DATABASE_PATH` can override it.

| Table | Purpose |
| --- | --- |
| `users` | UUID, unique username, display name, bcrypt password hash, consecutive failures, lock expiry, creation/update timestamps |
| `security_settings` | Current server-enforced toggles and thresholds |
| `login_events` | Real or simulated event type, outcome, reason, source, optional IP, simulation marker, timestamp, optional comparison link |
| `simulation_comparisons` | Top-level saved scenario comparison and creation time |
| `simulation_runs` | Baseline/protected totals, result, start/end, and immutable JSON settings snapshot |
| `simulation_attempts` | Ordered fictional attempt result, masked password, reason, control and challenge fields |

Schema synchronization is enabled only in development. It is disabled in production, where migrations would need to be introduced before deployment. Existing data persists across normal restarts.

## Authentication and password hashing

`POST /api/auth/login` validates a username/password DTO, looks up the account, and compares the submitted password against the stored bcrypt hash using `bcryptjs`. Demo seeding hashes passwords with bcrypt cost 12 and creates only missing accounts. It never overwrites an existing user's password. The backend does not log the submitted password; events record generic reasons and usernames, not credentials. Password hashes are excluded from response DTOs.

Successful authentication issues a signed JWT with user ID (`sub`) and username claims. Protected endpoints require `Authorization: Bearer <token>`. The guard verifies signature and expiry. `GET /api/auth/me` re-reads the public profile. The browser keeps the token in memory only.

`JWT_SECRET`, database path, port, frontend origin, environment, expiration, seeding, and synchronization come from environment configuration. Startup validates environment values. `scripts/setup-local.ps1` generates a private local JWT secret and does not replace a valid existing secret.

## Rate limiting

The login rate limiter tracks request timestamps per direct client IP in a process-local map. The active window and request count come from SQLite security settings. Rejected requests return HTTP 429 and create a `rate_limit` blocked event. Proxy forwarding headers are not trusted. The map is bounded; counters are not shared across workers and clear on backend restart.

## Account lockout

Failed real login attempts increment the user's consecutive failure count when lockout is enabled. Reaching `maxFailedAttempts` stores `lockedUntil` and records an `account_lockout` event. Further attempts during the lockout are rejected (HTTP 423) and logged. A successful login resets the count and lock expiry. Settings are read from the database for authentication requests.

## Attack simulation engine

`AttackScenarioService` supplies fixed fictional brute-force, credential-stuffing, and suspicious-login fixture sequences. `SimulationPolicyService` evaluates each sequence locally. Baseline disables rate limit, lockout, and suspicious-login challenge; the protected run uses a copied snapshot of current saved settings. Each run allocates independent in-memory policy state and never calls the authentication service or reads/writes real `users` rows. The attempts use credential-shaped fixtures that correspond to the local demo accounts to make the comparison deterministic; they do not send requests to any service.

Each attempt stores a fixed masked-password display value only, along with outcome, protection, reason, challenge state, and fictional device/location labels as applicable. The comparison, runs, attempts, and derived simulation events are saved transactionally. History details return the original settings snapshot and chronological attempts.

## Event logging and analytics

Real login successes/failures, account lockouts, and rate-limit blocks are recorded as non-simulation events. Simulation attempts create events with `isSimulation: true`, event type `simulation`, scenario/mode source labels, and a comparison ID. Simulation addresses are null. Query filters and pagination are validated. Event/history/dashboard ordering is newest-first with a stable record-ID tie-break where applicable.

Dashboard metrics are database aggregates separated between real and simulated activity. The Flutter dashboard does not fabricate counts; its charts use the returned comparison and outcome totals.

## Security controls and boundaries

- Backend DTO validation rejects unrecognized fields and validates setting ranges.
- Helmet sets standard HTTP security headers; CORS allows only the configured Flutter origin.
- Authentication and settings routes enforce authorization in NestJS.
- Passwords are hashed, hashes and JWT secrets are not returned by APIs, and demo passwords are kept out of the Flutter bundle.
- Simulation fixtures are local and isolated; no external attack traffic or real account mutation occurs.
- The reset helper requires an explicit typed confirmation, backs up the database, clears only event/simulation records and lock state, restores default settings, and preserves password hashes.

## Known limitations

- This is a classroom/local demo, not production-ready identity infrastructure.
- Login rate-limit state is process-local and resets at restart; it is not distributed or durable.
- The suspicious-login action is a simulated step-up challenge, not MFA or identity verification.
- Demo credentials and deterministic fixture patterns are public within project documentation/source and must never be reused in real deployments.
- SQLite automatic synchronization is development-only; production migrations, multi-instance deployment, TLS termination, distributed rate limiting, account recovery, and operational monitoring are outside scope.
- Frontend JWT session ends on refresh by design.
- The reset tool targets a local SQLite path inside `backend/` and should be run only after stopping the API.
