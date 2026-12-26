# Incident report 1: SSH brute-force and account compromise

**This was a safe, planned test in a private lab.** The attacker, the account and the passwords were all part of the test.

| | |
|---|---|
| Date | Dec 26, 2026 |
| Analyst | Kashyap Patel |
| Severity | Alert: Medium. Raised to High after the successful login was found |
| Target | soc-ubuntu (192.168.64.2), account `labuser` |
| Source | 192.168.64.1 (the Mac that hosts the lab) |
| Result | Account compromised. Two harmless commands were run |

## Summary
One address failed to log in to `labuser` over SSH 10 times in 25 seconds. The detection rule raised one alert. 52 seconds after the last failure, the same address logged in to the same account with the correct password and ran `whoami` and `date`. The session lasted less than one second.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 17:57:12.175 | First failed password | auth.log |
| 17:57:23.992 | Fifth failed password, which reaches the rule's threshold | auth.log |
| 17:57:37.585 | Tenth and last failed password | auth.log |
| 17:58:06.696 | Alert created | Kibana |
| 17:58:30.032 | Successful password login to `labuser` | auth.log |
| 17:58:30.262 | `whoami` run by user ID 1001 | auditd |
| 17:58:30.263 | `date` run by user ID 1001 | auditd |
| 17:58:30.263 | Session closed | auth.log |

The alert came 43 seconds after the threshold was reached and 23 seconds before the successful login.

An earlier test, from 17:40:43 to 17:41:09, also made 10 failures. The rule did not exist yet, so it made no alert.

## Investigation
**1. Is the alert real?** Yes. The logs show 10 separate failed passwords from one address, about 2 to 3 seconds apart. That steady pace looks like a script.

![Alert in Kibana](../docs/screenshots/04-brute-force-alert.png)

**2. Did the attacker get in?** Yes. A search for all SSH logins from that address showed the failures and then one success.

    FROM filebeat-*
    | WHERE event.dataset == "system.auth" AND event.action == "ssh_login" AND source.ip == "192.168.64.1"
    | KEEP @timestamp, event.outcome, user.name, source.ip, system.auth.ssh.method
    | SORT @timestamp ASC

![Failures followed by a success](../docs/screenshots/05-investigation-success-after-failures.png)

**3. What did they do?** They ran `whoami` and `date`. User ID 1001 was confirmed as `labuser` with the `id` command.

    FROM filebeat-*
    | WHERE event.dataset == "auditd.log" AND process.executable IN ("/usr/bin/whoami", "/usr/bin/date")
    | KEEP @timestamp, process.executable, user.*
    | SORT @timestamp ASC

![Commands after the login](../docs/screenshots/06-commands-after-login.png)

**4. What is still unclear?** `date` also ran four times as root under the same login, just before `whoami`. These are most likely Ubuntu's welcome-message scripts, which run at login. This was not proven. The search looked only for `whoami` and `date`, so other programs run during the login were not reviewed.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1110.001 Password Guessing | 10 failed passwords for one account | The rule |
| T1078.003 Valid Accounts: Local Accounts | Successful login to `labuser` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |
| T1033 System Owner/User Discovery | `whoami` | Investigation |
| T1124 System Time Discovery | `date` | Investigation |

## Response
In a real incident, I would:
1. Lock the account and end its sessions.
2. Block the source address.
3. Reset the password and check whether it is used anywhere else.
4. Review everything the account ran, and look for new accounts, scheduled tasks and SSH keys.
5. Turn off SSH password logins, use keys instead, and limit repeated tries with a tool such as fail2ban.

None of these were needed in the lab. The throwaway account is deleted after the test.

## False positives
| Harmless cause | How to tell |
|---|---|
| Someone forgot their password | Few tries at an uneven pace, from their usual address |
| A script has an old password | Same account and address, repeating on a schedule |
| Many people share one address | Several accounts failing from a known office or VPN address |
| Approved security scan | Known scanner address and an agreed time |

## Limits
- An attacker who stays under 5 failures in about 6 minutes is not caught.
- An attack spread over many addresses is not caught, because the rule counts each address separately.
- The rule does not say whether the attacker got in. An analyst has to check. A second rule for "failures, then a success" would help.
- It covers SSH only.
- It was tested with one script, one account and one address. Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine that was attacked. An attacker with root could change them.

## Files
- Rule: [rules/ssh-brute-force.md](../rules/ssh-brute-force.md)
- Raw logs: [sample-logs/ssh-bruteforce-auth.log](../sample-logs/ssh-bruteforce-auth.log)
- Test script: [scripts/bruteforce-test.sh](../scripts/bruteforce-test.sh)
