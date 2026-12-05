# LoginLab contributor instructions

## Project scope and structure

LoginLab is a local educational authentication security simulator. Keep the Flutter Web frontend and NestJS backend separate. The backend owns authentication, security policy, simulation behavior, and persistence; Flutter communicates with it over REST. Use SQLite locally. Do not add Firebase, paid APIs, cloud services, or external infrastructure.

The repository layout is `frontend/`, `backend/`, `docs/`, and `scripts/`. Read `docs/PROJECT_SPEC.md` and `docs/API_CONTRACT.md` before work that crosses the frontend/backend boundary. Work only on the requested phase and stop when that phase is complete.

## Architecture and code conventions

- Frontend: Flutter Web and Dart; use Riverpod for shared state, go_router for navigation, `http` for REST calls, and fl_chart only for data-backed charts.
- Backend: NestJS, TypeScript, SQLite, TypeORM, bcryptjs, JWT, class-validator, class-transformer, and NestJS ConfigModule.
- Keep controllers thin and put application behavior in services. Keep frontend API configuration centralized and models typed.
- Use clear feature-oriented names and small, focused modules. Validate external input at API boundaries. Avoid unnecessary abstractions and duplicated logic.
- Keep API responses and persisted data documented in `docs/API_CONTRACT.md` when they change.

## Security boundaries

- Never store plaintext passwords, log submitted passwords, expose password hashes, or commit real secrets. Use environment variables and keep `.env` files out of version control.
- Enforce authentication protections in the backend. Frontend controls are configuration inputs, never the enforcement boundary.
- Simulations must be deterministic, local, and isolated from real accounts and authentication state. Never send attack traffic to external systems or use real IP geolocation.
- Mark simulated events clearly and avoid including credentials in general event logs.
- Use development-only database schema synchronization; production must not automatically synchronize schemas.
- Treat demo credentials as disposable local-only credentials.

## Design rules

Use a restrained charcoal interface with muted green as the main accent, red for threats, amber for warnings, and neutral gray for secondary details. Use readable sans-serif typography and monospace for logs and technical identifiers. Prefer precise spacing, subtle borders, clear tables, and functional status indicators. Avoid excessive gradients, glow, glass effects, decorative clutter, stock imagery, and fabricated statistics.

## Testing and reporting

- Add or update automated tests for behavior that is implemented in the requested phase. Run the relevant checks and report their actual results; never claim an unrun check passed.
- Frontend baseline checks: `flutter analyze` and `flutter test` from `frontend/`.
- Backend baseline checks: `npm test` and `npm run build` from `backend/`.
- Do not suppress a failing check merely to make it pass. Explain environmental blockers and remaining limitations clearly.
- Preserve existing user files and inspect code before modifying it. Do not implement later phases without an explicit request.
