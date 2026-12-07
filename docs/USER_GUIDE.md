# LoginLab User Guide

LoginLab is a locally hosted classroom simulator for authentication attacks and defensive controls. It uses fictional, fixed scenarios and local data. It does not contact external services.

## First-time setup on Windows

1. Install Node.js 24 (with npm), Flutter with Web support, and Google Chrome.
2. From the project root, run:

   ```powershell
   .\scripts\setup-local.ps1
   ```

   The script creates `backend/.env` if needed, generates a private local JWT secret, enables missing-only demo-user seeding, installs missing backend dependencies, and runs `flutter pub get`. It leaves an existing valid secret in place. Seeding does not change the passwords of accounts that already exist.

3. Open two PowerShell windows from the project root. In the first run `.scriptsstart-backend.ps1`. In the second run `.scriptsstart-frontend.ps1`.
4. Chrome opens LoginLab at `http://localhost:5000`. The API runs at `http://localhost:3000/api`.

For manual startup, run `npm run start:dev` from `backend/` and `flutter run -d chrome --web-port 5000` from `frontend/`.

## Demo credential

| Role | Username | Password |
| --- | --- | --- |
| Administrator | `lab.admin` | `LabAdmin!2026` |

This is a disposable local demonstration account. The login screen offers this username; the password is documented here and is not embedded in the Flutter bundle. Attack simulations use isolated fictional fixtures and do not require signing in as those fixture users.

## Sign in and navigate

Enter a username and password, then select **Sign in**. The dashboard summarizes saved authentication events and simulation results. Use the left rail or compact navigation rail to open **Overview**, **Attack lab**, **Security controls**, **Event logs**, and **Simulation history**. Use the top-right sign-out button to end the in-memory session.

The token is held in browser memory. Refreshing the page signs you out; sign in again. A rejected or expired token also returns you to the login screen.

## Demonstrate an attack

1. Open **Attack lab**. Start with **Brute force** and choose **Run comparison**.
2. Read the verdict at the top. The two run cards identify **Baseline / Protections off** and **Protected / Saved protections**. `EXPOSED` means a fictional attacker reached a valid credential; `DEFENDED` means active protections blocked the attempt; `STEP-UP REQUIRED` means the suspicious login was challenged and not approved.
3. Expand the attempt timelines by reading each ordered attempt and its outcome/reason. Open **Event logs** to see the saved simulated activity. Open **Simulation history** to reopen the complete stored comparison.
4. For the clearest brute-force comparison, the default five-failure lockout and ten-requests-per-minute rate limit stop the last valid guess from succeeding in the protected run. The baseline has those controls disabled.

Other scenarios are **Credential stuffing** (a fictional reused-credential list across lab accounts) and **Suspicious login** (a valid fixture login that the saved suspicious-login control can challenge). No scenario sends network traffic or changes real account password/lockout data.

## Change controls

Open **Security controls**. Enable or disable rate limiting, account lockout, and suspicious-login challenges; change the numeric limits; then select **Save changes**. The backend validates and enforces saved settings. A new simulation records the settings snapshot used for that run, so later edits do not alter old results. The baseline always runs with protections disabled.

## Review events and history

In **Event logs**, filter by event type, outcome, or real/simulated source. Select an event row for details. Use the pager for older events. In **Simulation history**, select a comparison to open its full ordered attempts. Dashboard charts and counts are derived from saved backend records; new activity can be loaded with **Refresh**.

## Restore a clean demonstration

1. Stop the backend terminal with `Ctrl+C`.
2. From the project root, run `.scripts\reset-demo-data.ps1` and type `RESET` when prompted.
3. The script backs up the configured local database, clears event/simulation history, resets lockout counters and restores default security settings. It preserves user accounts and their password hashes; it does not delete the SQLite file or project files.
4. Start the backend and frontend again. The existing demo passwords are unchanged. Keep the generated backup file if you may need the previous history.

## Troubleshooting

- **Setup script says a tool is missing:** install Node.js/npm or Flutter with Web support, reopen PowerShell, and retry.
- **JWT secret error:** run `scripts/setup-local.ps1`; it fills the local secret if it is missing or still the example placeholder.
- **Login says credentials are incorrect:** use the exact account table above. Seeding creates only missing users and does not reset passwords. Use the reset script only if you want to clear activity; it will not change passwords.
- **Frontend cannot connect:** keep both services running, use port 3000 for the API and 5000 for Flutter, and check `backend/.env` `FRONTEND_ORIGIN=http://localhost:5000`.
- **Backend already uses port 3000:** stop the other backend process before starting another copy.

For API routes and response fields see [API_CONTRACT.md](API_CONTRACT.md). For security boundaries and implementation details see [TECHNICAL_DOCUMENTATION.md](TECHNICAL_DOCUMENTATION.md).
