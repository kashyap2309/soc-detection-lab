# Incident report 4: New account given admin rights

**This was a safe, planned test in a private lab.** The login, the accounts and the commands were all part of the test.

| | |
|---|---|
| Date | Dec 26, 2026 |
| Analyst | Kashyap Patel |
| Severity | High |
| Target | soc-ubuntu (192.168.64.2) |
| Account used | `kashyap` (user ID 1000) |
| Accounts created | `labnormal` (no admin rights) and `labadmin` (admin rights) |
| Source | 192.168.64.1 (the Mac that hosts the lab) |
| Result | `labadmin` got admin rights 2 seconds after it was created. It was never used |

## Summary
Someone logged in as `kashyap` over SSH and used `sudo` to create two accounts. One of them, `labadmin`, was then added to the `sudo` group, which lets its members run commands as root. Attackers do this to keep a way back in, even if the first account is locked. The detection rule raised one High alert about 13 seconds after the admin rights were given. It ignored `labnormal`, which never got admin rights.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 21:18:41.418 | `kashyap` logs in over SSH with a password from 192.168.64.1 | auth.log |
| 21:18:46.366 | `kashyap` runs `useradd` through `sudo` | auth.log |
| 21:18:46.380 | `labnormal` is created (user ID 1001) | auth.log |
| 21:18:51.408 | `kashyap` runs `useradd` through `sudo` again | auth.log |
| 21:18:51.426 | `labadmin` is created (user ID 1002) | auth.log |
| 21:18:53.456 | `kashyap` runs `usermod -aG sudo labadmin` through `sudo` | auth.log |
| 21:18:53.470 | `labadmin` is added to the `sudo` group | auth.log |
| 21:18:53.484 | `kashyap` disconnects | auth.log |
| 21:19:06.061 | Alert created | Kibana |

A practice run did the same thing from 20:58:17 to 20:58:24, before the rule existed. The rule was turned on soon after and also raised an alert for it, at 21:07:05.

## Investigation
**1. Is the alert real?** Yes. `labadmin` was created at 21:18:51 and added to `sudo` at 21:18:53.

![Alerts in Kibana: the real run on top, the practice run below](../docs/screenshots/16-account-creation-alert.png)

**2. Who did it, and from where?** `kashyap`, from 192.168.64.1. The `sudo` lines show the exact commands. The audit log agrees: `useradd` and `usermod` ran as root, but the login user ID (`auid`) was still 1000, which is `kashyap`. That number stays the same after `sudo`, so it shows who was really behind a root command.

    FROM filebeat-*
    | WHERE event.dataset == "system.auth"
        AND @timestamp >= "2026-12-26T21:18:00Z" AND @timestamp < "2026-12-26T21:19:00Z"
        AND (source.ip IS NOT NULL OR system.auth.sudo.command IS NOT NULL
          OR (process.name == "useradd" AND user.name IS NOT NULL) OR message LIKE "*to group*")
    | KEEP @timestamp, process.name, user.name, source.ip, system.auth.sudo.command, message
    | SORT @timestamp

![The login, the sudo commands and the new accounts](../docs/screenshots/17-account-creation-investigation.png)

**3. Can the new account be used?** Not with a password. `passwd -S labadmin` showed `L`, which means the password is locked. Its home folder held only the three standard files, so there was no SSH key to log in with either.

**4. Was the new account used?** No. The login log had 0 sessions for `labadmin` when it was checked, a few minutes after the alert.

My first search said 1. That was a mistake in the search: `sudo` writes every command to the same log, so the search had counted its own command line. A more exact search showed 0 real sessions.

**5. What is still unclear?** The logs show that `kashyap` did it, but not whether it was the real person or someone with a stolen password. In a real case, I would ask them.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1136.001 Create Account: Local Account | `useradd` created `labadmin` | The rule |
| T1098.007 Additional Local or Domain Groups | `usermod` added `labadmin` to `sudo` | The rule |
| T1548.003 Sudo and Sudo Caching | `useradd` and `usermod` were run through `sudo` | Investigation |
| T1078.003 Valid Accounts: Local Accounts | Login to `kashyap` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |

## Response
In a real incident, I would:
1. Ask the account owner and the system's admins whether this was planned.
2. If it was not, lock the new account, remove it from `sudo` and end its sessions. Keep the logs before deleting anything.
3. End the session of the account that made it, and change that account's password.
4. List what both accounts did, and look for SSH keys, scheduled tasks and other new accounts.
5. Search other machines for the same account name and source address.

## False positives
| Harmless cause | How to tell |
|---|---|
| An admin sets up a colleague's account | A known admin, a real person's name, and a request or ticket |
| A setup tool creates an admin account on a new server | It happens at build time and looks the same on every server |

Installing software also creates accounts. Installing Kibana created a `kibana` account on this VM. The rule needs the `sudo` group too, so an account like that does not match.

## Limits
- It covers the `sudo` group only. Other ways to get admin rights, such as a file in `/etc/sudoers.d`, a second account with user ID 0, or the `docker` or `lxd` group, are not caught.
- It covers `useradd` and `usermod` only. `gpasswd -a` was not tested and is not caught, because the rule does not look at that program. `adduser` was not tested.
- Editing `/etc/passwd` or `/etc/group` by hand is not caught. The audit rules record those changes, but this rule does not read them.
- An attacker who waits more than 15 minutes before adding admin rights is missed.
- An existing account that gets admin rights is not caught.
- If an account is deleted and made again with the same name within 15 minutes, the rule measures from the first one, so the time gap can be wrong.
- The rule matches on account name only. With more than one machine, it would also need to match on host name.
- Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine that was attacked.

## Files
- Rule: [rules/account-creation-sudo.md](../rules/account-creation-sudo.md)
- Raw logs: [sample-logs/account-creation-auth.log](../sample-logs/account-creation-auth.log) and [sample-logs/account-creation-audit.log](../sample-logs/account-creation-audit.log)
- Test script: [scripts/account-creation-test.sh](../scripts/account-creation-test.sh)
