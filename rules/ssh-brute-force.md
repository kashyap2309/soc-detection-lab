# Rule: SSH brute-force, many failed logins from one address

| Setting | Value |
|---|---|
| Kibana rule type | Threshold |
| Index pattern | `filebeat-*` |
| Group by | `source.ip` |
| Threshold | 5 or more |
| Runs every | 1 minute, with 5 minutes of extra look-back |
| Severity / risk score | Medium / 47 |
| ATT&CK | Credential Access (TA0006), Brute Force (T1110), Password Guessing (T1110.001) |

## Query (KQL)

    event.dataset : "system.auth" and event.action : "ssh_login" and event.outcome : "failure"

## Why it is built this way
- It counts by address, not by account, so it also covers one address trying many accounts.
- Five failures is more than most people make by mistake, and low enough to catch a short attack.
- The extra look-back stops an attack from being missed when it falls across two runs.

## Test result
Tested on Dec 26, 2026 with `scripts/bruteforce-test.sh`: 10 failed logins made 1 alert.

The exported Kibana rule is in `ssh-brute-force.kibana.ndjson`. It can be imported on the Detection rules page.

The Sigma version is in `ssh-brute-force.sigma.yml`. It has not been converted or tested.
