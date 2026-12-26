# Rule: Suspicious Bash, Base64 text decoded into a shell

| Setting | Value |
|---|---|
| Kibana rule type | ES\|QL |
| Index pattern | `filebeat-*` |
| Runs every | 1 minute, with 5 minutes of extra look-back |
| Severity / risk score | Medium / 47 |
| ATT&CK | Execution (TA0002), Command and Scripting Interpreter (T1059), Unix Shell (T1059.004) |

## Query (ES|QL)

    FROM filebeat-* METADATA _id, _index, _version
    | WHERE event.dataset == "auditd.log" AND user.audit.id IS NOT NULL
        AND process.executable IN ("/usr/bin/base64", "/usr/bin/bash", "/usr/bin/dash")
    | EVAL time_slot = DATE_TRUNC(2 seconds, @timestamp)
    | INLINE STATS base64_count = COUNT(*) WHERE process.executable == "/usr/bin/base64" BY process.parent.pid, time_slot
    | WHERE base64_count > 0 AND process.executable IN ("/usr/bin/bash", "/usr/bin/dash")
    | KEEP @timestamp, process.executable, process.pid, process.parent.pid, base64_count, user.audit.id, _id, _index, _version

## How it works
1. Find every start of `base64`, `bash` and `dash` by a logged-in user.
2. Put the records into 2-second time slots.
3. For each parent process and time slot, count how many times `base64` started.
4. Show the shells that have a `base64` next to them. Each one becomes an alert.

In `base64 -d | bash`, one parent starts both programs at almost the same moment. That is the pattern.

## Why it is built this way
- `base64` and `bash` had the same timestamp, down to the millisecond, in both test runs. A rule that needs one to come first could miss them. This one ignores the order.
- `_id` lets Kibana recognise a record it has already used, so the 5-minute look-back does not make duplicate alerts.
- Medium severity, because admins and install scripts sometimes do this for normal reasons.

## Test result
Tested on Dec 26, 2026 with `scripts/suspicious-bash-test.sh`: one normal `base64 -d` and one `base64 -d | bash` made 1 alert, for the shell. There was still 1 alert more than 6 minutes later.

`dash` is in the rule but was not tested.

The exported Kibana rule is in `suspicious-bash-base64.kibana.ndjson`. The Sigma version is in `suspicious-bash-base64.sigma.yml`. It has not been converted or tested.
