# Incident Report: Windows attack simulations and detection gap closure

| Field | Value |
|---|---|
| Report ID | IR-003 |
| Date | 2026-11-26 (UTC) |
| Analyst | Lab analyst |
| Host | `WIN11-CLIENT` (domain `soclab.local`), Sysmon + Wazuh agent |
| Severity | Medium (simulated activity, no real compromise) |
| Status | Closed. Two detection gaps found and fixed with custom rules, re-tested live. |
| MITRE ATT&CK | T1059.001, T1053.005, T1087, T1136.001, T1070.001 |

## Summary

Five harmless attack simulations were run on the Windows 11 client with `scripts/windows-sim/run-scenarios.ps1`. Each one reproduces the log footprint of a common attacker technique and undoes itself. Wazuh detected four of the five out of the box. **The scheduled task was not detected at all, and event log clearing was only rated level 5.** Two custom rules were written (`detections/wazuh/windows_rules.xml`), installed, and proven with a second live run.

## Detection results (first run, stock Wazuh rules)

| # | Simulation | ATT&CK | Detected | Rule(s), level |
|---|---|---|---|---|
| 2 | Encoded PowerShell command | T1059.001 | Yes | 92057 "PowerShell spawned a process which executed a base64 encoded command", **12** |
| 3 | Scheduled task created and removed | T1053.005 | **No** | none |
| 6 | Domain account and group discovery | T1087 | Yes, low | 92031, 92033, 92039 "Discovery activity", **3** |
| 9 | Local admin created, added to Administrators, deleted | T1136.001 | Yes | 92040 "net1.exe executed a user creation command" (12), 60154 "Administrators Group Changed" (12), 60109 created (8), 60111 deleted (8) |
| 10 | Application event log cleared | T1070.001 | Yes, low | 63104 "A Windows log file was cleared", **5** |

Evidence: `screenshots/win11-simulation-run.png`, `screenshots/wazuh-windows-sim-summary.png`.

## Gap analysis

- **Scheduled task (T1053.005).** Sysmon recorded the `schtasks.exe /Create` process, but no stock Wazuh rule alerts on it. Scheduled tasks are one of the most common persistence methods, so this gap matters.
- **Log clearing (T1070.001).** Detected, but at level 5 it sits among routine noise. Clearing logs destroys evidence and almost never happens legitimately, so it should be high severity.
- **Discovery (T1087).** Detected at level 3. On its own that is reasonable (administrators run `net` commands), so it was left alone. A future improvement is a correlation rule for several discovery commands in a short window.

## Fix: custom rules

| Rule | Level | Logic | ATT&CK |
|---|---|---|---|
| 100200 | 10 | Sysmon process creation where the image is `schtasks.exe` and the command line contains `/create` | T1053.005 |
| 100201 | 12 | Child of stock rule 63104 (event log cleared), raised in severity | T1070.001 |

Verification: `wazuh-analysisd -t` passed, the manager restarted cleanly, then scenarios 3 and 10 were re-run.

## Re-test (custom rules live)

| Time (UTC) | Rule | Level | Description |
|---|---|---|---|
| 23:35:38 | 100200 | 10 | Scheduled task created via schtasks.exe on WIN11-CLIENT.soclab.local: possible persistence |
| 23:35:45 | 100201 | 12 | Windows event log cleared on WIN11-CLIENT.soclab.local: possible anti-forensics |

Both fired on the first attempt. Evidence: `screenshots/win11-retest-3-10.png`, `screenshots/wazuh-custom-rules-firing.png`.

## Other observations

- **False positives from PowerShell itself.** Rules 92213 (level 15), 92205 and 92217 fired whenever a PowerShell session started, because PowerShell writes and deletes temporary policy-test files. This is the same pattern documented in IR-001. Recommendation: tune these for the `__PSScriptPolicyTest_*` file name.
- **Domain discovery was denied.** The simulation ran as a local account, so the domain controller refused the `net ... /domain` queries ("System error 5, access is denied"). The attempts were still logged and detected, which is the realistic outcome for an attacker without domain credentials.
- **Clock drift.** The client's clock was one hour behind the Wazuh server, so its own "UTC" timestamps were one hour early. Mismatched clocks make incident timelines unreliable. Fix: make sure the client syncs time from the domain controller.
- **Not covered: credential dumping (scenario 4, T1003.001).** Simulating it safely needs a purpose-built test tool, so it was deliberately excluded.

## Response (if this were real)

Isolate the host, review the scheduled task's action and the new account's activity before deletion, collect the remaining event logs (the Application log was cleared), and check other hosts for the same command lines.

## Lessons learned

1. Running simulations is the fastest way to find out what a SIEM actually misses. The scheduled-task gap was invisible until tested.
2. Severity matters as much as detection: log clearing was detected but would have been lost in the noise at level 5.
3. Always confirm a test really ran. The first re-test silently ran nothing, because `powershell -File` turned `-Only 3,10` into the number 310. The script now parses the list itself.
4. Re-test every new rule against live activity before trusting it.
