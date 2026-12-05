# Phase 4 Integration Report

## Result

The frontend and backend API contracts were checked together, integration issues were fixed, automated suites passed, and the running local API was exercised over HTTP. Interactive browser testing could not be performed in this environment: no browser surface was available and the computer-use native connection failed. Flutter widget tests exercised the application routes and user flows instead.

## Features verified

- API paths, methods, request payloads, response models, Bearer authorization, CORS, validation, and error handling match the NestJS API.
- Login success, generic invalid-credential failures, protected requests, logout redirect, and in-memory token behavior are covered. The HTTP API accepted valid demo credentials and rejected incorrect, unknown, and invalid-token requests with the expected status codes.
- The Flutter route flow covers login, dashboard, navigation, protected-page redirect, logout, brute-force simulation display, event log detail, history detail, and dashboard statistics.
- Live API checks covered baseline/protected behavior for brute force and credential stuffing, plus the suspicious-login challenge; persisted attempts, events, and dashboard counts; pagination and scenario/event filters; settings persistence and application to later simulations; and immutable per-run settings snapshots.
- Event logs distinguish real from simulated activity and use stable newest-first ordering, including equal timestamps. Account-lockout filtering uses the backend's `account_lockout` event type.
- Invalid settings, malformed or failed API responses, network errors, empty data, and unauthorized responses have validation or UI handling covered by code and tests.
- The local SQLite demo user hashes were inspected without printing them: both use bcrypt format, match the documented local demo passwords, and are not plaintext. The frontend source and built web bundle do not contain those demo passwords.
- Simulations use fictional local fixtures and do not call external services or modify real user rows.

## Bugs fixed

- Corrected the event log filter from `lockout` to the persisted `account_lockout` event type.
- Made history/event ordering deterministic for records sharing the same timestamp.
- Removed demo passwords from the Flutter bundle; the UI now suggests usernames only.
- Expired/invalid protected requests now clear the in-memory token and return the user to sign-in.
- API errors now distinguish connection/timeouts, malformed JSON, and unexpected response shapes.
- Fixed a constrained layout overflow in the attack scenario cards and a logout redirect race in the app shell.
- Fixed a Flutter Material ink-layer warning on the settings toggles.
- Added regression tests for the API client, route flow, protected controls, unauthorized logout, and account-lockout event filtering.

## Tests and checks

| Command/check | Result |
| --- | --- |
| `cd backend; npm test` | Passed: 17 tests across 4 files |
| `cd backend; npm run build` | Passed |
| `cd backend; npm run lint` | Passed |
| `cd frontend; flutter analyze` | Passed: no issues found |
| `cd frontend; flutter test` | Passed: 14 tests |
| `cd frontend; flutter build web` | Passed |
| Live API integration checks | Passed: 26 assertions, then 9 persistence/restart assertions |
| Interactive browser UI | Not run: browser unavailable in this environment |

## Remaining limitations

- Rate-limit counters live in process memory and reset when the backend restarts. This is documented and appropriate for the single-process local demo.
- Suspicious-login step-up is a simulation, not production MFA.
- Interactive browser behavior still needs a manual check on a machine with Chrome available.
- Production database migrations are not configured; schema synchronization is disabled in production.

## Run locally

First follow the root README's one-time setup: copy `backend/.env.example` to `backend/.env`, set a private `JWT_SECRET`, enable `DEMO_SEED_ENABLED=true` for local demo-account creation, and install dependencies. The seed only creates missing users and does not reset existing passwords.

Start the backend in one PowerShell terminal:

```powershell
cd "C:\Flutter Projects\login_lab\backend"
npm run start:dev
```

Start Flutter Web in another PowerShell terminal:

```powershell
cd "C:\Flutter Projects\login_lab\frontend"
flutter run -d chrome --web-port 5000
```

The default API is `http://localhost:3000/api`; Flutter's development origin must stay at `http://localhost:5000` for the default CORS configuration. Demo usernames and passwords are documented in the root README.
