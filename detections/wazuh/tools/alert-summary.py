#!/usr/bin/env python3
"""
Summarise recent Wazuh alerts for one agent, for incident reports.

Run on the Wazuh server:
    sudo python3 alert-summary.py WIN11-CLIENT 30          # last 30 minutes
    sudo python3 alert-summary.py WIN11-CLIENT 30 --detail # one line per alert

It reads /var/ossec/logs/alerts/alerts.json and prints, per rule: how many
times it fired, the first and last time (UTC), level, MITRE technique IDs and
the description. Noise rules listed in NOISE are hidden.
"""
import json
import sys
from datetime import datetime, timedelta, timezone

ALERTS = "/var/ossec/logs/alerts/alerts.json"
NOISE = {"60137", "60106", "60227"}  # logoff, logon success, routine service noise


def parse_time(ts):
    # Wazuh format: 2026-11-26T23:24:45.123+0000
    return datetime.strptime(ts[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    agent, minutes = sys.argv[1], int(sys.argv[2])
    detail = "--detail" in sys.argv
    since = datetime.now(timezone.utc) - timedelta(minutes=minutes)

    rows = []
    with open(ALERTS, encoding="utf-8", errors="replace") as f:
        for line in f:
            if agent not in line:
                continue
            try:
                a = json.loads(line)
            except ValueError:
                continue
            if a.get("agent", {}).get("name") != agent:
                continue
            t = parse_time(a["timestamp"])
            if t < since:
                continue
            r = a.get("rule", {})
            if r.get("id") in NOISE:
                continue
            cmd = (a.get("data", {}).get("win", {}).get("eventdata", {}).get("commandLine") or "")
            rows.append((t, r.get("id", "?"), r.get("level", 0),
                         ",".join(r.get("mitre", {}).get("id", [])), r.get("description", ""), cmd))

    if not rows:
        print(f"No alerts for {agent} in the last {minutes} minutes.")
        return

    if detail:
        for t, rid, lvl, mitre, desc, cmd in sorted(rows):
            print(f"{t:%H:%M:%S}  {rid:>6}  L{lvl:<2} {mitre:<14} {desc[:70]}")
            if cmd:
                print(f"{'':27}cmd: {cmd[:100]}")
        return

    groups = {}
    for t, rid, lvl, mitre, desc, _ in rows:
        g = groups.setdefault(rid, [0, t, t, lvl, mitre, desc])
        g[0] += 1
        g[1] = min(g[1], t)
        g[2] = max(g[2], t)

    print(f"Alerts for {agent}, last {minutes} min (UTC). Sorted by level.")
    print(f"{'RULE':>6} {'LVL':>3} {'N':>3}  {'FIRST':8} {'LAST':8}  {'MITRE':<14} DESCRIPTION")
    for rid, (n, first, last, lvl, mitre, desc) in sorted(groups.items(), key=lambda kv: (-kv[1][3], kv[1][1])):
        print(f"{rid:>6} {lvl:>3} {n:>3}  {first:%H:%M:%S} {last:%H:%M:%S}  {mitre:<14} {desc[:75]}")


if __name__ == "__main__":
    main()
