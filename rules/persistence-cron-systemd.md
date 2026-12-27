# Rule: Persistence, cron or systemd file changed by hand

| Setting | Value |
|---|---|
| Kibana rule type | ES\|QL |
| Index pattern | `filebeat-*` |
| Runs every | 1 minute, with 5 minutes of extra look-back |
| Severity / risk score | Medium / 47 |
| ATT&CK | Persistence (TA0003): Scheduled Task/Job, Cron (T1053.003) and Create or Modify System Process, Systemd Service (T1543.002) |

## Logging it needs
No new logging was needed. The first lab audit rules (`configs/auditd/soc-lab.rules`, key `persistence`) already watch these places for changes:
- `/etc/crontab`, `/etc/cron.d/` and `/var/spool/cron/`
- `/etc/systemd/system/`

## Query (ES|QL)

    FROM filebeat-* METADATA _id, _index, _version
    | WHERE event.dataset == "auditd.log"
        AND (auditd.log.key LIKE "persistence*" OR auditd.log.nametype IN ("CREATE", "NORMAL"))
    | INLINE STATS changed_file = MAX(auditd.log.name) WHERE auditd.log.nametype IN ("CREATE", "NORMAL")
        BY host.name, @timestamp, auditd.log.sequence
    | WHERE auditd.log.key LIKE "persistence*" AND changed_file IS NOT NULL
        AND process.executable != "/usr/bin/dpkg"
    | KEEP @timestamp, changed_file, process.executable, user.audit.id, event.action, host.name, _id, _index, _version

## How it works
1. auditd writes several records for each event. One has the program and user, another has the file name. They share an event number, `auditd.log.sequence`.
2. `INLINE STATS` uses that number to put the file name next to the program.
3. The rule keeps events where a file in a watched place was created or changed, and drops the ones made by `dpkg`, Ubuntu's package installer.

## Why it is built this way
- Installing software often adds scheduled jobs and services. Leaving out `dpkg` removes that noise.
- Deleting a file does not make an alert, because `DELETE` records are not used.
- The event number starts again after a restart, so the rule also matches on time and host name.
- `_id` lets Kibana recognise a record it has already used, so the look-back does not make duplicate alerts.

## Test result
Tested on Dec 26, 2026 (local time) with `scripts/persistence-test.sh`:

| Activity | Program | Alert |
|---|---|---|
| Normal: a package adds a file to `/etc/cron.d` | `dpkg` | No |
| Persistence: a job is written by hand into `/etc/cron.d` | `tee` | Yes, 1 |
| Cleanup: both files are removed | `rm`, `dpkg` | No |

The alert came about 16 seconds after the job was written. Six minutes later there was still 1 alert.

Only the cron folder was tested. The systemd part uses the same logic, but no systemd file was created.

The exported Kibana rule is in `persistence-cron-systemd.kibana.ndjson`. The Sigma version is in `persistence-cron-systemd.sigma.yml`. It has not been converted or tested.
