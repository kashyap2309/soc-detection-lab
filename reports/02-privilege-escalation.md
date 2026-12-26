# Incident report 2: Privilege escalation through a weak sudo rule

**This was a safe, planned test in a private lab.** The account, the weak rule and the commands were all part of the test.

| | |
|---|---|
| Date | Dec 26, 2026 |
| Analyst | Kashyap Patel |
| Severity | High |
| Target | soc-ubuntu (192.168.64.2) |
| Account used | `labuser` (user ID 1001), a normal user |
| Source | 192.168.64.1 (the Mac that hosts the lab) |
| Result | `labuser` got a root shell. Two harmless commands were run as root |

## Summary
`labuser` was allowed to run one program, `find`, as root without a password. `find` can start other programs, so `labuser` used it to start a shell as root. The shell ran `whoami` and `id`, and the session ended. The detection rule raised one High alert 28 seconds after the root shell started.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 18:40:39.965 | `kashyap` creates `/etc/sudoers.d/labuser`, the weak rule | auth.log, auditd |
| 18:52:19.438 | `labuser` logs in over SSH with a password | auth.log |
| 18:52:19.647 | `labuser` runs `find` as root in the normal way | auditd |
| 18:52:24.653 | `labuser` runs `sudo find ... -exec /bin/sh` | auditd |
| 18:52:24.665 | `find` runs as root (process 1510) | auditd |
| 18:52:24.666 | `find` starts a root shell (process 1511) | auditd |
| 18:52:24.668 | The root shell runs `whoami` and `id` | auditd |
| 18:52:24.678 | Session closed | auth.log |
| 18:52:52.663 | Alert created | Kibana |

An earlier practice run, from 18:42:05 to 18:42:10, did the same thing. The rule did not exist yet, so it made no alert.

## Investigation
**1. Is the alert real?** Yes. The shell ran as root, but the login account was `labuser`. The shell's parent was `find`, which does not normally need a shell.

![Alert in Kibana](../docs/screenshots/08-privesc-alert.png)

**2. How did they get root?** The process IDs form a chain: `sudo` (1509) started `find` (1510), which started `dash` (1511). `dash` is Ubuntu's `/bin/sh`.

    FROM filebeat-*
    | WHERE event.dataset == "auditd.log" AND user.audit.id == "1001" AND user.effective.id == "0"
        AND @timestamp >= "2026-12-26T18:52:24Z" AND @timestamp < "2026-12-26T18:52:25Z"
    | KEEP @timestamp, process.executable, process.pid, process.parent.pid, user.id, user.effective.id
    | SORT @timestamp ASC

![The process chain from sudo to a root shell](../docs/screenshots/09-privesc-process-chain.png)

The full command is in auth.log:

    sudo: labuser : ... USER=root ; COMMAND=/usr/bin/find /etc/hostname -maxdepth 0 -exec /bin/sh -c 'echo "After: I am $(whoami)"; id' ;

**3. What did they do as root?** They ran `whoami` and `id`. The raw audit log shows no other program started by the root shell.

**4. Why was it possible?** The file `/etc/sudoers.d/labuser` held this line:

    labuser ALL=(root) NOPASSWD: /usr/bin/find

The logs show that `kashyap` created it at 18:40:39, about 12 minutes before the attack. Here it was part of the test. In a real case, I would ask that admin whether they made the change and why.

**5. What is still unclear?** auditd here records programs that start and changes to a few key files. It does not record every file that was read or changed.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1548.003 Sudo and Sudo Caching | `sudo find` used to start a root shell | The rule |
| T1059.004 Unix Shell | `/bin/sh` started by `find` | The rule |
| T1078.003 Valid Accounts: Local Accounts | Successful login to `labuser` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |
| T1033 System Owner/User Discovery | `whoami` and `id` | Investigation |

## Response
In a real incident, I would:
1. Lock the account and end its sessions.
2. Remove the weak sudo rule.
3. Treat the whole machine as compromised, because root can change anything, including logs.
4. Look for new accounts, scheduled tasks, SSH keys and changed system files.
5. Check every sudo rule on other machines for programs that can start a shell. The GTFOBins website lists them.
6. Give people only the exact command they need, with fixed options.

In the lab, the weak rule and `labuser` were deleted after the test.

## False positives
| Harmless cause | How to tell |
|---|---|
| An admin runs `find` with `-exec` and a shell | A known admin account and an expected command |
| An admin opens a shell from inside `vim` | A known admin account, during planned work |
| A software install runs `find` or `awk` with a shell | `apt` or `dpkg` ran just before, under the same login |

## Limits
- It covers `find`, `vim` and `awk` only. Many other programs can be misused the same way, such as `less`, `python3`, `perl` and `tar`.
- Only `find` was tested.
- It looks for `dash` and `bash` only. An attacker who uses `find` to run another program directly as root is not caught.
- The shell must start within 5 minutes of the program. A shell opened later from a long `vim` session is not caught.
- A copied or renamed program is not caught, because the rule checks the file path.
- `find` and the shell started 1 millisecond apart. If both got the same timestamp, the rule might miss them. This was not tested.
- It does not catch other ways to become root, such as a kernel flaw or a stolen root password.
- Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine that was attacked. An attacker with root could change them.

## Files
- Rule: [rules/privesc-root-shell.md](../rules/privesc-root-shell.md)
- Raw logs: [sample-logs/privesc-auth.log](../sample-logs/privesc-auth.log) and [sample-logs/privesc-audit.log](../sample-logs/privesc-audit.log)
- Test script: [scripts/privesc-test.sh](../scripts/privesc-test.sh)
