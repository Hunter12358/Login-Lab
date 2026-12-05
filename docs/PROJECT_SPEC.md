# LoginLab Project Specification

## Purpose

LoginLab is a locally hosted university cybersecurity application that demonstrates common authentication attacks and shows how authentication controls change their outcomes. It is an educational simulator, not production identity software.

## Features and implementation status

- A Flutter Web client for sign-in, security settings, monitoring, and simulation results (Phase 3 implemented).
- A local REST backend that owns authentication and security decisions.
- Configurable account lockout, request rate limiting, and suspicious-login detection.
- Deterministic simulations comparing an unprotected baseline with the saved protections.
- Persisted security events and simulation history with dashboard summaries.

The Phase 1 backend, Phase 2 simulation/event/history/dashboard APIs, Phase 3 Flutter Web client, Phase 4 integration review, and Phase 5 presentation polish and documentation are implemented.

## Technology stack

| Area | Technology |
| --- | --- |
| Frontend | Flutter Web, Dart, Riverpod, go_router, http, fl_chart |
| Backend | Node.js, NestJS, TypeScript |
| Persistence | SQLite with TypeORM and the better-sqlite3 driver |
| Authentication/security | bcryptjs password hashing, JWT, class-validator, class-transformer, NestJS ConfigModule |

The application runs locally on Windows. It does not depend on Firebase, paid APIs, cloud services, or external infrastructure.

## Application architecture

The `frontend/` Flutter Web app calls the `backend/` NestJS API through REST. The backend owns validation, account authentication, security policy, simulation execution, event generation, and database access. SQLite persists users, security settings, authentication events, and simulation history. The UI must display backend data rather than fabricated dashboard values.

## Database responsibilities

The SQLite store contains user account data (including password hashes and lockout state), current security settings, login/security events, comparison records, simulation runs, and individual attempt results. Each run stores the settings snapshot used for that comparison. Development schema synchronization is enabled; production schema migrations are not yet configured and automatic synchronization is disabled in production.

## Security concepts demonstrated

- Password hashing and safe credential handling.
- Rate limiting repeated authentication attempts.
- Temporary account lockout after consecutive failures.
- Suspicious-login detection with a clearly labeled simulated step-up challenge.
- Baseline-versus-protected comparisons using isolated, deterministic local scenarios.
- Event logging and review of real versus simulated activity.

Simulations use fictional credentials and data, never target external services, and never mutate real login state.

## Design direction

LoginLab uses the tagline **Learn Security. Build Safer Systems.** The interface should feel like a professional security monitoring lab: dark charcoal surfaces, muted green accents, restrained red and amber statuses, clean sans-serif text, and monospace technical details. Keep spacing precise and components functional. Avoid generic dashboard templates, excessive gradients or glow, glass effects, stock imagery, and decoration without a purpose.

## Development phases

0. Project foundation, architecture, documentation, and starter apps.
1. Backend persistence, authentication, and server-side security controls.
2. Isolated simulation engine, event history, and dashboard analytics.
3. Complete Flutter Web application connected to the API.
4. End-to-end integration, correctness, security review, and fixes.
5. Final polish, local demo scripts, and presentation documentation.

Phase 0 established the repository foundation. Phase 1 implements persistent authentication, JWT login, rate limiting, account lockout, settings, and health. Phase 2 implements isolated comparisons, persistent history, event filtering, and database-backed summary analytics. Phase 3 implements the Flutter Web application. Phase 4 verifies the API integration, authentication flow, scenario behavior, event/history consistency, settings persistence, and error handling. Phase 5 adds responsive interaction polish, local Windows setup/start/reset helpers, user and technical guides, a presentation script, and a demo checklist.
