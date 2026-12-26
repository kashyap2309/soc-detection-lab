# Incident report 3: Hidden command decoded into Bash

**This was a safe, planned test in a private lab.** The login and the commands were all part of the test.

| | |
|---|---|
| Date | Dec 26, 2026 |
| Analyst | Kashyap Patel |
| Severity | Medium |
| Target | soc-ubuntu (192.168.64.2) |
| Account used | `kashyap` (user ID 1000) |
| Source | 192.168.64.1 (the Mac that hosts the lab) |
| Result | A hidden command ran as `kashyap`. It only ran `whoami`, `id` and `uname -a` |

## Summary
Someone logged in as `kashyap` over SSH, decoded Base64 text and passed the result straight to a new Bash shell. Base64 turns text into a string that people cannot easily read, so attackers use it to hide commands. The shell ran three harmless commands that show the user and the system. The detection rule raised one Medium alert about 12 seconds after the shell started.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 19:24:27.103 | `kashyap` logs in over SSH with a password | auth.log |
| 19:24:27.284 | Normal `base64 -d`, with no shell next to it | auditd |
| 19:24:32.286 | `base64 -d` (process 1836) and `bash` (process 1837) start from the same parent (process 1830) | auditd |
| 19:24:32.288 | The new shell runs `whoami` | auditd |
| 19:24:32.289 | The new shell runs `id` | auditd |
| 19:24:32.292 | The new shell runs `uname -a` | auditd |
| 19:24:32.300 | Session closed | auth.log |
| 19:24:44.195 | Alert created | Kibana |

An earlier practice run, from 19:11:14 to 19:11:19, did the same thing. The rule did not exist yet, so it made no alert.

## Investigation
**1. Is the alert real?** Yes. `base64 -d` and `bash` started from the same parent in the same millisecond. `bash` had no script name or options, which fits a shell that reads its commands from another program.

![Alert in Kibana](../docs/screenshots/11-suspicious-bash-alert.png)

**2. What did the hidden command do?** The new shell was process 1837. Programs with 1837 as their parent show what it did: `whoami`, `id` and `uname`.

    FROM filebeat-*
    | WHERE event.dataset == "auditd.log" AND user.audit.id == "1000"
        AND @timestamp >= "2026-12-26T19:21:45Z" AND @timestamp < "2026-12-26T19:24:45Z"
        AND process.executable IN ("/usr/bin/base64", "/usr/bin/bash", "/usr/bin/whoami", "/usr/bin/id", "/usr/bin/uname")
    | KEEP @timestamp, process.executable, process.pid, process.parent.pid
    | SORT @timestamp DESC

![The decoded shell and the commands it ran, newest first](../docs/screenshots/12-suspicious-bash-process-chain.png)

**3. Who ran it, and from where?** `kashyap` logged in from 192.168.64.1 with a password. In a real case, I would ask that person whether they ran it.

**4. Did it get root access?** No sign of it. The shell and its three commands ran as user ID 1000, not as root.

**5. What is still unclear?** The Base64 text itself is not in the audit log. `echo` is built into Bash, so it does not start a program that auditd can record. The log shows which programs ran, but not the full hidden command.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1059.004 Unix Shell | `bash` started next to `base64` | The rule |
| T1140 Deobfuscate/Decode Files or Information | `base64 -d` | The rule |
| T1027.010 Command Obfuscation | The command was hidden as Base64 | Known from the test script, not from the logs |
| T1033 System Owner/User Discovery | `whoami` and `id` | Investigation |
| T1082 System Information Discovery | `uname -a` | Investigation |
| T1078.003 Valid Accounts: Local Accounts | Login to `kashyap` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |

## Response
In a real incident, I would:
1. Ask the account owner whether they ran the command.
2. If they did not, end the session, lock the account and change its password.
3. List everything the decoded shell started, and look for downloads, new files and network connections.
4. Check for new accounts, SSH keys and scheduled tasks.
5. Search other machines for the same pattern and the same source address.

## False positives
| Harmless cause | How to tell |
|---|---|
| An install or admin script decodes a built-in script and runs it | A known tool, during planned work |
| A script uses `base64` for data and starts a shell at about the same time | The shell runs a normal script and has no odd child programs |

A simpler rule for "any shell" would be noisy. In this one login, Ubuntu's welcome-message step ran first and 22 root shell starts were logged before the test shell. Many of them name scripts in `/etc/update-motd.d`. The rule ignored all 22, because none had `base64` next to it.

## Limits
- It covers `base64` only. `openssl`, `python3`, `xxd` and other tools can also decode text.
- It looks for `bash` and `dash` only. Text passed to `python3` or `perl` is not caught. `dash` was not tested.
- A download passed straight to a shell, such as `curl ... | bash`, is not caught.
- `base64 -d | sudo bash` is probably not caught, because `sudo` would be the shell's parent. This was not tested.
- Saving the decoded text to a file and running it later is not caught.
- Time is split into fixed 2-second slots. If `base64` and the shell fall on each side of a slot edge, they are missed.
- A copied or renamed program is not caught, because the rule checks the file path.
- The audit rule records logged-in users only, so background services are not covered.
- Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine that was attacked.

## Files
- Rule: [rules/suspicious-bash-base64.md](../rules/suspicious-bash-base64.md)
- Raw logs: [sample-logs/suspicious-bash-auth.log](../sample-logs/suspicious-bash-auth.log) and [sample-logs/suspicious-bash-audit.log](../sample-logs/suspicious-bash-audit.log)
- Test script: [scripts/suspicious-bash-test.sh](../scripts/suspicious-bash-test.sh)
