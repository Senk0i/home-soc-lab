# Attack scenarios

Run each scenario only inside the isolated lab. Snapshot the target first. For each one, record the expected detection, then the actual result in an incident report.

Windows scenarios 2, 3, 6, 9 and 10 are harmless simulations in [`scripts/windows-sim/run-scenarios.ps1`](../scripts/windows-sim/run-scenarios.ps1). Run it on the Windows client from an elevated prompt; use `-Only 3,10` to run selected scenarios.

| # | Scenario | ATT&CK | Target | Detection | Status |
|---|---|---|---|---|---|
| 1 | SSH brute force against the honeypot | T1046, T1110 | DMZ honeypot | Rules 100101 to 100103 | Run, see [IR-002](../incident-reports/IR-002-ssh-bruteforce-honeypot.md) |
| 2 | Encoded PowerShell execution | T1059.001 | Windows client | Stock rule 92057 (level 12) | Run, detected, see [IR-003](../incident-reports/IR-003-windows-attack-simulations.md) |
| 3 | Scheduled task persistence | T1053.005 | Windows client | **Missed by stock rules**; custom rule 100200 added | Run, gap closed, see [IR-003](../incident-reports/IR-003-windows-attack-simulations.md) |
| 4 | Credential dumping (LSASS access) | T1003.001 | Windows client | Sysmon event 10 | Deferred: needs a purpose-built safe test tool |
| 5 | Web attack on DVWA (SQLi) | T1190 | DMZ Docker host | Web log + Wazuh rule | Planned |
| 6 | Account discovery and AD enumeration | T1087 | Windows client to domain controller | Stock rules 92031, 92033, 92039 (level 3) | Run, detected at low severity, see [IR-003](../incident-reports/IR-003-windows-attack-simulations.md) |
| 7 | Lateral movement (pass-the-hash or PsExec) | T1021 | AD hosts | Windows events 4624/4648, Sysmon | Planned |
| 8 | Honeypot interaction and port scan | T1046 | DMZ | Honeypot logs + firewall logs | Planned |
| 9 | New local admin account | T1136.001 | Windows client | Stock rules 92040, 60154 (level 12), 60109, 60111 | Run, detected, see [IR-003](../incident-reports/IR-003-windows-attack-simulations.md) |
| 10 | Log clearing | T1070.001 | Windows client | Stock rule only level 5; custom rule 100201 raises to 12 | Run, gap closed, see [IR-003](../incident-reports/IR-003-windows-attack-simulations.md) |
| 11 | Longer SSH brute force (triggers the volume rule) | T1110 | DMZ honeypot | Honeypot rule 100110 (5 failures in 60 seconds) | Planned |
| 12 | Interactive honeypot session (commands and downloads) | T1059.004, T1105 | DMZ honeypot | Honeypot rules 100104, 100105 | Planned |
| 13 | LLM-driven pentest run with ARTEX against DVWA | T1595, T1190 | DMZ web app | DVWA access logs (Wazuh), plus honeypot rules if ARTEX probes SSH | Parked, see [docs/attacks/artex.md](../docs/attacks/artex.md) |
