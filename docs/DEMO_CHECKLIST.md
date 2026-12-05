# LoginLab Demo Checklist

## Before class

- [ ] On Windows, install Node.js 24 (npm), Flutter with Web support, and Chrome.
- [ ] From the project root run `.scripts\setup-local.ps1` once. It sets up `.env`, a local JWT secret, demo seeding, and dependencies.
- [ ] Check `backend/.env`: `NODE_ENV=development`, `FRONTEND_ORIGIN=http://localhost:5000`, `DEMO_SEED_ENABLED=true`.
- [ ] If you want a clean activity history, stop the backend and run `.scripts\reset-demo-data.ps1`; type `RESET`. The script creates a backup and preserves account password hashes.
- [ ] Start the backend with `.scripts\start-backend.ps1`.
- [ ] Start the frontend with `.scripts\start-frontend.ps1` in another PowerShell window. Chrome should open on port 5000.
- [ ] Confirm `http://localhost:3000/api/health` returns `{"status":"ok"}`.
- [ ] Sign in once using the demo credentials in the root README. Verify the overview loads and no connection/error banner is shown.
- [ ] Leave the initial security settings enabled: rate limiting, account lockout (5 failures), and suspicious-login detection. If changed, save defaults or reset demo data.
- [ ] Keep both terminal windows open. Do not launch a second backend on port 3000.

## Six-minute demonstration

1. [ ] Sign in as `lab.admin` (`LabAdmin!2026`) and show dashboard metrics come from persisted API data.
2. [ ] Open **Attack lab**. Explain all scenarios are fictional, deterministic, and local.
3. [ ] Run **Brute force**. Compare baseline `EXPOSED` with protected `DEFENDED` and explain saved controls.
4. [ ] Read several individual attempts and their reason/outcome.
5. [ ] Open **Event logs**, filter source to **Simulated**, and show corresponding events and event detail.
6. [ ] Open **Simulation history**, select the comparison, and show saved attempts and configuration snapshot.
7. [ ] Return to **Overview** and show the activity/outcome charts reflect the saved run.
8. [ ] If time permits, run **Credential stuffing** or **Suspicious login** and explain the blocked/challenged verdict.
9. [ ] Conclude that layered server-side controls change outcomes; note the step-up event is a teaching simulation, not real MFA.

## Troubleshooting at the podium

- **Backend does not start:** read its terminal output; verify Node/npm, `.env`, JWT secret, and port 3000. Run setup if dependencies/config are missing.
- **Flutter cannot start Chrome:** install Chrome and Flutter web support; verify the frontend dependencies with `flutter pub get`.
- **Connection error in UI:** check both services are running, API health responds, frontend is on port 5000, and `.env` has the matching CORS origin.
- **Demo password does not work:** use the README credential table. Seeding is missing-account-only. Reset clears activity and restores settings but does not change existing passwords.
- **Page refresh returns to login:** this is expected; the JWT is in memory and must be reissued by signing in again.

## After the presentation

- Stop the frontend and backend with `Ctrl+C` in each terminal.
- Keep the SQLite database and its reset backup if you want to retain the demonstration history.
