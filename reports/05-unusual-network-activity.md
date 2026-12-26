# Incident report 5: Port scan from soc-ubuntu

**This was a safe, planned test in a private lab.** The login, the normal connections and the scan were all part of the test. Nothing outside the lab was contacted.

| | |
|---|---|
| Date | Dec 26, 2026 |
| Analyst | Kashyap Patel |
| Severity | Medium |
| Scan came from | soc-ubuntu (192.168.64.2) |
| Scan target | 192.168.64.1 (the Mac that hosts the lab) |
| Account used | `kashyap` (user ID 1000) |
| Program | `/usr/bin/nc.openbsd` (netcat) |
| Result | 30 ports tried, 20 to 49. All refused the connection |

## Summary
Someone logged in to soc-ubuntu as `kashyap` over SSH and used `nc` to try 30 different ports on 192.168.64.1. Attackers do this after getting into one machine, to find services on other machines that they could attack next. The detection rule raised one Medium alert about 34 seconds later. It ignored 20 normal connections to a single port just before the scan.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 22:10:11.978 | `kashyap` logs in over SSH with a password from 192.168.64.1 | auth.log |
| 22:10:12.149 to 22:10:12.169 | 20 connections to 192.168.64.2 port 22 (the normal activity) | audit.log |
| 22:10:17.171 | `nc -znv -w 1 192.168.64.1 20-49` starts | audit.log |
| 22:10:17.174 to 22:10:17.189 | 30 connection attempts to 192.168.64.1, one for each port | audit.log |
| 22:10:17.202 | `kashyap` disconnects | auth.log and audit.log |
| 22:10:51.737 | Alert created | Kibana |

A practice run did the same thing at 21:58, before the rule existed. It is not in the alerts, because it was too old for the rule's look-back when the rule was turned on.

## Investigation
**1. Is the alert real?** Yes. The alert counted 30 connections to 192.168.64.1. The raw audit log shows ports 20 to 49, each tried once.

![The alert in Kibana](../docs/screenshots/21-port-scan-alert.png)

**2. Which program and which user?** The alert does not say, because auditd puts the address and the program in separate records. They share an event number, so this search joins them:

    FROM filebeat-*
    | WHERE event.dataset == "auditd.log"
        AND @timestamp >= "2026-12-26T22:10:10Z" AND @timestamp < "2026-12-26T22:10:30Z"
        AND (auditd.log.record_type == "SOCKADDR" OR auditd.log.key LIKE "network*")
    | STATS program = MAX(process.executable), pid = MAX(process.pid), login_id = MAX(user.audit.id),
        address = MAX(auditd.log.laddr), port = MAX(auditd.log.lport) BY auditd.log.sequence
    | WHERE address IS NOT NULL
    | STATS connections = COUNT(*), ports = COUNT_DISTINCT(port), low = MIN(port), high = MAX(port),
        processes = COUNT_DISTINCT(pid) BY address, program, login_id
    | SORT ports DESC

![Connections grouped by address, program and user](../docs/screenshots/23-port-scan-investigation.png)

One single `nc` process made all 30 connections, under login user ID 1000, which is `kashyap`.

**3. Was it a person or a program?** The 30 attempts took about 15 thousandths of a second. That is a tool, not someone typing. The command log shows the port range `20-49` in one command.

**4. Where did the user come from?** The login log shows `kashyap` logged in from 192.168.64.1 less than 6 seconds before the scan. The login and the scan have the same audit session number, 22.

**5. Did the scan find anything?** No. The test script reported 30 refused, 0 open. The audit log alone cannot answer this, because it recorded the same "in progress" result for all 50 connections, including the 20 that worked.

**6. What is still unclear?** The logs show which account was used, but not whether it was the real person or someone with a stolen password. In a real case, I would ask them.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1046 Network Service Discovery | `nc` tried 30 ports on one address | The rule |
| T1078.003 Valid Accounts: Local Accounts | Login to `kashyap` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |

## Response
In a real incident, I would:
1. Ask the account owner and the security team whether a scan was planned.
2. If it was not, isolate the machine from the network and keep its logs.
3. End the session and change the account's password.
4. Check the scanned machine for logins or connections from this one, before and after the scan.
5. Look at what else the account did, and search other machines for the same activity.

## False positives
| Harmless cause | How to tell |
|---|---|
| An approved security scan | It comes from a known scanner at a planned time |
| An admin checks which ports are open | A known admin, with a request or ticket |
| A monitoring tool checks many services on one server | Same ports, same schedule, every day |

## Limits
- **Slow scans** are missed. Fewer than 15 ports in about 6 minutes makes no alert.
- **Wide scans** are missed. Trying one port on many machines never reaches 15 ports on one address.
- **Background services** are not recorded. The audit rules cover logged-in users only, so a scan from a hacked web server would not be seen.
- **Some scan types** should not be recorded, because they send packets without using `connect`. One example is the half-open scan that `nmap` can do as root. This was not tested.
- Scans coming **into** soc-ubuntu are not covered. The rule sees outgoing connections only.
- The audit log does not show whether a port was open.
- Filebeat only partly understands the address record. In a check before the test, the record had an `error.message`, and its time was about 0.7 seconds late. The address and port were correct. Exact times in this report come from the raw audit log.
- IPv6 is in the audit rules and the query but was not tested.
- Normal daily use was not measured, so the false positive rate and the extra log volume are unknown.
- The logs are stored on the machine that made the scan.

## Files
- Rule: [rules/port-scan.md](../rules/port-scan.md)
- Audit rules: [configs/auditd/soc-lab-network.rules](../configs/auditd/soc-lab-network.rules)
- Raw logs: [sample-logs/port-scan-auth.log](../sample-logs/port-scan-auth.log) and [sample-logs/port-scan-audit.log](../sample-logs/port-scan-audit.log)
- Test script: [scripts/port-scan-test.sh](../scripts/port-scan-test.sh)
