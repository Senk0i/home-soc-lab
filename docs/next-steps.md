# Next steps

Running list of what to do when the lab is next started.

## 1. A real-time honeypot dashboard in Wazuh (done, imported 2026-11-26)

**Why:** checking alerts with `grep` on the server console works, but it is slow to read and does not show trends. A SOC analyst works in a dashboard.

**What to build** (in the Wazuh dashboard, under Dashboards or Visualize):
- Live alert feed filtered to `rule.groups: honeypot`, auto-refreshing every few seconds
- Alerts over time (line or bar chart), split by rule ID
- Top attacker source addresses
- Count of honeypot logins (rule 100103) as a headline number
- Table of the most recent alerts with time, level, rule description and source address
- Optional MITRE ATT&CK view for the techniques the honeypot rules map to

**How:** the dashboard already ships with Wazuh, so no new software is needed. The honeypot rules tag every alert with the `honeypot` group, which makes the filters simple. Export the finished dashboard as a saved-objects `.ndjson` file into `detections/wazuh/dashboards/` so it can be rebuilt from the repo, and add a sanitized screenshot to `screenshots/`.

**Use it for:** re-running `attack-scenarios/scripts/01-ssh-bruteforce-honeypot.sh` and watching the alerts appear live.

## 2. Finish the honeypot test coverage
- Trigger rule 100110 (brute force) with a longer list of rejected passwords.
- Exercise rules 100104 (command run) and 100105 (file download) with an interactive honeypot session.

## 3. Windows-side detections
Scenarios 2, 3, 6, 9 and 10 run on 2026-11-26 ([IR-003](../incident-reports/IR-003-windows-attack-simulations.md)); two gaps closed with rules 100200 and 100201. Remaining: scenario 7 (lateral movement), a discovery correlation rule, tuning the PowerShell temp-file false positives, and fixing the client's one-hour clock drift.

## 4. ARTEX LLM-driven pentest (scenario 13)
Installed on Kali in a Docker Compose stack. See [docs/attacks/artex.md](attacks/artex.md). Pending: aim it at DVWA, run a scoped test, and write `incident-reports/IR-003-artex-dvwa.md` from the results.

## 5. Housekeeping
- Write `REBUILD.md`, a start-to-finish runbook so the lab can be rebuilt from the repo.
- Add a `lab-start.ps1` and `lab-stop.ps1` for one-command start and shutdown.

## Session log

- 2026-11-26: lab resumed after a month in saved state (Wazuh needed the usual manager restart). Kali moved back to the lab network with its fixed address. Honeypot dashboard imported. Windows simulations run, IR-003 written, two custom Windows rules added and proven live.
