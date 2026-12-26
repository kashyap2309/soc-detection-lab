# Rule: Privilege escalation, root shell started by find, vim or awk

| Setting | Value |
|---|---|
| Kibana rule type | Event Correlation (EQL) |
| Index pattern | `filebeat-*` |
| Runs every | 1 minute, with 5 minutes of extra look-back |
| Severity / risk score | High / 73 |
| ATT&CK | Privilege Escalation (TA0004), Abuse Elevation Control Mechanism (T1548), Sudo and Sudo Caching (T1548.003) |

## Query (EQL)

    sequence with maxspan=5m
      [any where event.dataset == "auditd.log" and user.effective.id == "0" and user.audit.id != "0" and process.executable in ("/usr/bin/find", "/usr/bin/vim.basic", "/usr/bin/mawk", "/usr/bin/gawk")] by process.pid
      [any where event.dataset == "auditd.log" and user.effective.id == "0" and user.audit.id != "0" and process.executable in ("/usr/bin/dash", "/usr/bin/bash")] by process.parent.pid

## How it works
1. A program that should not need to start a shell runs as root for someone who logged in as a normal user.
2. That same program starts a shell. The rule links the two events: the parent process ID of the shell must match the process ID of the program.

`user.audit.id` is the account that logged in. It stays the same after sudo. `user.effective.id` is the account the program runs as, and 0 means root.

## Why it is built this way
- A simpler rule for "any root shell" would be noisy. A 7-second window around the practice login held 49 matching program records. Most were probably Ubuntu's welcome-message scripts.
- Linking the two events ignores a normal `sudo find`.

## Test result
Tested on Dec 26, 2026 with `scripts/privesc-test.sh`: one normal `sudo find` and one `find` that started a root shell made 1 alert, for the root shell.

Only `find` was tested. `vim` and `awk` are in the rule but were not tested.

The exported Kibana rule is in `privesc-root-shell.kibana.ndjson`. The Sigma version is in `privesc-root-shell.sigma.yml`. It has not been converted or tested.
