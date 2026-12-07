# LoginLab

**Learn Security. Build Safer Systems.**

LoginLab is a local university project for learning authentication security. The Flutter Web frontend communicates with a NestJS REST API, which owns authentication, security settings, simulations, and local SQLite persistence. This is an educational application, not production identity software.

## Prerequisites

- Windows 10 or later
- Flutter SDK with Web support
- Node.js 24 or a compatible supported release, and npm
- Git (recommended)

## First-time setup on Windows

Install Node.js 24 (with npm), Flutter with Web support, and Chrome. From the project root run:

```powershell
.\scripts\setup-local.ps1
```

The script creates `backend/.env`, generates a private JWT secret, enables missing-only demo account seeding, installs backend packages if needed, and checks Flutter packages. It preserves an existing valid secret and never resets an existing account password.

### Demo credential

| Username | Password |
| --- | --- |
| `lab.admin` | `LabAdmin!2026` |

This disposable credential is intended for the local development database only. Attack simulations use isolated fictional fixtures and do not require signing in as those fixture users.

## Start the application

Open two PowerShell terminals at the project root. Start the API in the first:

```powershell
.\scripts\start-backend.ps1
```

Start Flutter Web in the second:

```powershell
.\scripts\start-frontend.ps1
```

Chrome opens at `http://localhost:5000`. The API listens at `http://localhost:3000/api`; keep the frontend on port 5000 to match the default CORS setting. For manual startup, run `npm run start:dev` from `backend/` and `flutter run -d chrome --web-port 5000` from `frontend/`. The SQLite database is stored at `backend/data/loginlab.sqlite` and persists across restarts.

To prepare a clean classroom demo, stop the backend and run `.\scripts\reset-demo-data.ps1` from the project root. Type `RESET` to confirm. It backs up the database, clears saved events/simulations, resets settings and lockout counters, and preserves user accounts and password hashes.

## Implemented API (Phases 1 and 2)

- `GET /api/health`
- `POST /api/auth/login`
- `GET /api/auth/me` (Bearer JWT required)
- `GET /api/settings` and `PATCH /api/settings` (Bearer JWT required)
- `POST /api/lab/simulations/compare` (Bearer JWT required)
- `GET /api/lab/simulations` and `GET /api/lab/simulations/:id` (Bearer JWT required)
- `GET /api/events` (Bearer JWT required)
- `GET /api/dashboard/summary` (Bearer JWT required)

Simulations run locally against isolated fictional accounts. They make no external requests and do not modify real login accounts.

## Frontend (Phase 5)

The Flutter Web app includes sign in, an API-backed overview, three simulation scenarios, saved security controls, paginated event logs, and simulation history with comparison details. All pages require a backend login except the sign-in screen. The form suggests demo usernames; enter the matching password from the local demo account table above. Demo passwords are not embedded in the frontend. API errors include retry actions where appropriate; HTTP 401 responses clear the in-memory token and redirect to sign in. JWTs are cleared on page reload, so sign in again after a reload. Charts are built only from backend summary values.

The frontend does not contain a mock-data mode. If the API is unavailable, it shows the connection error and retry action rather than sample metrics.

## Share project context with an AI

From the project root, run:

```powershell
.\scripts\dump-project.ps1
```

The script creates `artifacts/LoginLab-AI-Context.md`, a single Markdown file with every included file's relative path and complete contents, plus the project goal/scope and a readable snapshot of local SQLite database schemas and rows. Binary project assets are included as Base64. Password hashes and secret/token-like values are redacted, and `backend/.env` is included only with secret values redacted. The raw database bytes are represented as readable JSON instead. The dump itself, `.git` history, IDE state, logs, SQLite journal sidecars, and generated `build`/`dist` output are omitted by default. Installed `node_modules` and `.dart_tool` caches are also omitted because they are reproducible third-party dependencies. Add `-IncludeDependencies` or `-IncludeBuildOutput` only if you specifically need those local generated copies; this can produce a very large dump.

Attach the generated Markdown file to your AI conversation. Run the command again after project changes to refresh the snapshot. The local disposable demo credentials remain visible where they are documented in the project.

## Checks

Run from `frontend/`:

```powershell
flutter analyze
flutter test
```

Run from `backend/`:

```powershell
npm test
npm run build
npm run lint
```

Backend tests use an in-memory SQLite database and do not alter the local development database.

## Documentation

- `AGENTS.md` - persistent project instructions
- `docs/PROJECT_SPEC.md` - purpose, architecture, and phases
- `docs/API_CONTRACT.md` - implemented API details
- `docs/USER_GUIDE.md` - first-use, screens, controls, demo, reset, and troubleshooting
- `docs/TECHNICAL_DOCUMENTATION.md` - architecture, data, authentication, controls, simulations, and limits
- `docs/PRESENTATION_SCRIPT.md` - timed university talk track
- `docs/DEMO_CHECKLIST.md` - preflight and exact demonstration sequence
- `docs/PHASE_4_INTEGRATION_REPORT.md` - integration verification, fixes, test results, limits, and startup commands
