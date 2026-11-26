# Detections

Custom detection content for the lab's Wazuh SIEM. Each detection documents what it looks for, why it matters, how it was tested, and which MITRE ATT&CK technique it maps to.

## Cowrie honeypot rules

File: [`wazuh/cowrie_rules.xml`](wazuh/cowrie_rules.xml), rule IDs 100100 and up.

**Why these exist.** The Cowrie honeypot on `Docker-DMZ` writes one JSON line per event. The Wazuh agent ships those lines to the server and its built-in JSON decoder splits them into fields, but Wazuh's default ruleset has no rules for those fields. Without custom rules the events are stored and never raise an alert.

**Why severity is raised.** Nothing legitimate ever talks to a honeypot, so any connection is suspicious and anything that logs in or types a command is hostile by definition.

| Rule | Level | Fires on | ATT&CK |
|---|---|---|---|
| 100100 | 0 | Any Cowrie event (anchor for the rules below, never alerts itself) | n/a |
| 100101 | 5 | New connection to the fake SSH port | T1046 Network Service Discovery |
| 100102 | 7 | Failed login attempt | T1110 Brute Force |
| 100103 | 10 | Login the honeypot accepted | T1078 Valid Accounts, T1110 |
| 100104 | 12 | Command typed in the fake shell | T1059.004 Unix Shell |
| 100105 | 13 | Attempt to download a file or payload | T1105 Ingress Tool Transfer |
| 100110 | 10 | 5 failed logins from one address within 60 seconds | T1110 Brute Force |

### How it was tested

1. **Syntax:** `wazuh-analysisd -t` on the Wazuh server returned success, so the server accepted the rule file.
2. **Rule logic, offline:** a fabricated Cowrie `cowrie.login.failed` event was fed to `wazuh-logtest`. It matched **rule 100102 at level 7**, with the description "Honeypot: failed SSH login for user 'root' from 192.168.1.150", mapped to Credential Access / Brute Force (T1110), and reported that an alert would be generated.
3. **Live traffic:** the brute-force scenario (`attack-scenarios/scripts/01-ssh-bruteforce-honeypot.sh`) produced 9 alerts from rules 100101, 100102 and 100103. Rule 100110 did not fire because only 2 guesses failed, and rules 100104 and 100105 were not exercised. See [IR-002](../incident-reports/IR-002-ssh-bruteforce-honeypot.md).

## Windows gap-closing rules

File: [`wazuh/windows_rules.xml`](wazuh/windows_rules.xml), rule IDs 100200 and up. Written after the Windows attack simulations showed what stock Wazuh misses. See [IR-003](../incident-reports/IR-003-windows-attack-simulations.md).

| Rule | Level | Fires on | ATT&CK | Gap it closes |
|---|---|---|---|---|
| 100200 | 10 | `schtasks.exe /create` (Sysmon process creation) | T1053.005 Scheduled Task | Not detected at all by stock rules |
| 100201 | 12 | Windows event log cleared (raises stock rule 63104) | T1070.001 Clear Windows Event Logs | Stock rule only level 5 |

**Tested:** `wazuh-analysisd -t` passed, then a live re-run of scenarios 3 and 10 fired both rules on the first attempt (23:35:38 and 23:35:45 UTC, 2026-11-26).

## Tools

- [`wazuh/tools/alert-summary.py`](wazuh/tools/alert-summary.py): run on the Wazuh server to summarise one agent's recent alerts by rule, level and MITRE technique (`sudo python3 alert-summary.py WIN11-CLIENT 30`). Add `--detail` for one line per alert with the command line.
- [`wazuh/dashboards/`](wazuh/dashboards/): the honeypot dashboard, kept as code.

## Installing

Copy the rule files (`cowrie_rules.xml`, `windows_rules.xml`) to `/var/ossec/etc/rules/` on the Wazuh server, run `/var/ossec/bin/wazuh-analysisd -t`, then `sudo systemctl restart wazuh-manager`. After a restart, confirm `wazuh-remoted` is running before trusting the SIEM.
