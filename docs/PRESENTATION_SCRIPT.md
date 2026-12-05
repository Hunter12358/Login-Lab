# LoginLab Presentation Script (5–7 minutes)

## 0:00–0:40 — Introduce LoginLab

“LoginLab is a locally hosted educational application that demonstrates how authentication defenses affect common login attacks. Flutter presents the lab, while the NestJS backend makes the security decisions and stores the results in SQLite. The attack scenarios use fixed fictional data and never contact an external service.”

## 0:40–1:20 — Explain the attacks

“A brute-force attack tries many password guesses against one account. Credential stuffing tries reused username/password pairs across accounts. A suspicious-login event can use a valid password but come from an unfamiliar device. The point is to see how different controls change each outcome.”

## 1:20–1:50 — Demonstrate normal login

Open `http://localhost:5000` and sign in as `lab.admin` using the local demo credentials from the README. Show the overview counts and explain that they come from the API database. Point out the navigation rail and sign out only if time permits.

## 1:50–2:45 — Run the brute-force baseline comparison

Open **Attack lab** and select **Brute force → Run comparison**. Explain the left baseline card runs with protections disabled. Show its ordered attempts and identify the successful valid guess at the end. Explain the fixture is fictional and local.

## 2:45–3:45 — Show active protections

Open **Security controls** briefly. Point to rate limiting and account lockout, their configured thresholds, and note that the backend validates and enforces saved settings. Return to **Attack lab** and read the protected card: with defaults enabled, repeated attempts are blocked before the final valid guess. Point to the `EXPOSED` baseline and `DEFENDED` protected verdicts. Explain the protected run stores a snapshot, so later settings edits do not rewrite this result.

## 3:45–4:35 — Compare credential stuffing or suspicious login

If time allows, return to the lab and run **Credential stuffing**. Show baseline success versus protected blocking from the configured rate/lockout limits. For **Suspicious login**, show that baseline accepts the fixture while protected execution reports `STEP-UP REQUIRED`; clarify that this is a simulation and not production MFA.

## 4:35–5:35 — Explain event logs and analytics

Open **Event logs**, filter to simulated activity, and open an event for the reason and comparison ID. Open **Simulation history** and reopen the run details. Return to **Overview** and show the charts update from saved comparison and attempt totals.

## 5:35–6:10 — Conclude

“The demo shows why layered defenses matter: rate limiting slows repetition, account lockout limits consecutive guesses, and additional verification can challenge unusual context. No single switch covers every situation. In a real system, these controls need careful tuning and monitoring, but LoginLab makes their effects visible and repeatable.”

## Timing notes

The core flow is about six minutes. Skip the second scenario or sign-out to shorten it. The exact sequence and preflight steps are in [DEMO_CHECKLIST.md](DEMO_CHECKLIST.md).
