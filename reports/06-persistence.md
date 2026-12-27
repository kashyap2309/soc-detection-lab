# Incident report 6: Scheduled job added to keep access

**This was a safe, planned test in a private lab.** The login, the job and the commands were all part of the test. The job only wrote a harmless line to the system log.

| | |
|---|---|
| Date | Dec 26, 2026 local time (Dec 27 in UTC) |
| Analyst | Kashyap Patel |
| Severity | Medium |
| Target | soc-ubuntu (192.168.64.2) |
| Account used | `kashyap` (user ID 1000), through `sudo` |
| File created | `/etc/cron.d/soc-lab-persist` |
| Source | 192.168.64.1 (the Mac that hosts the lab) |
| Result | The job ran as root every minute, even after the user logged out |

## Summary
Someone logged in as `kashyap` over SSH, used `sudo` to write a scheduled job into `/etc/cron.d`, and logged out one second later. The job kept running as root every minute with nobody logged in. Attackers do this so their code keeps running after they leave. The detection rule raised one Medium alert about 16 seconds after the file was written. It ignored a normal package install that added a file to the same folder.

## Timeline (UTC; local time is 7 hours earlier)
| Time | Event | Source |
|---|---|---|
| 00:52:15.621 | `kashyap` logs in over SSH with a password from 192.168.64.1 | auth.log |
| 00:52:19.874 | `kashyap` installs a test package through `sudo` (normal activity) | auth.log |
| 00:52:19.956 | `dpkg` adds `/etc/cron.d/soc-lab-normal` | audit.log |
| 00:52:24.983 | `kashyap` runs `tee /etc/cron.d/soc-lab-persist` through `sudo` | auth.log |
| 00:52:24.985 | `tee` creates the job file as root | audit.log |
| 00:52:25.007 | `kashyap` logs out | auth.log |
| 00:52:40.833 | Alert created | Kibana |
| 00:53:01.791 | The job runs as root | syslog |
| 00:54:01.814 | The job runs again | syslog |

A practice run did the same thing at 00:37 UTC, before the rule existed. It was too old for the rule's look-back, so it made no alert.

## Investigation
**1. Is the alert real?** Yes. The audit log shows `/usr/bin/tee` creating `/etc/cron.d/soc-lab-persist` at 00:52:24.

![The alert in Kibana](../docs/screenshots/27-persistence-alert.png)

**2. Who did it, and from where?** `kashyap`, from 192.168.64.1. The file was written as root (`uid=0`), but the login user ID (`auid`) was still 1000, which is `kashyap`.

**3. What does the job do?** The file says:

    * * * * * root /usr/bin/logger -t soc-lab-persist "SOC lab persistence test"

The five stars mean "every minute", and `root` is the user it runs as. `logger` only writes a line to the system log. In a real attack, this could be a program that calls back to the attacker.

**4. Did it run after the user left?** Yes. The session closed at 00:52:25, and the job ran at 00:53:01 and 00:54:01.

    FROM filebeat-*
    | WHERE @timestamp >= "2026-12-27T00:52:15Z" AND @timestamp < "2026-12-27T00:54:05Z"
        AND ((event.dataset == "system.auth" AND (system.auth.sudo.command LIKE "*soc-lab-persist"
            OR message LIKE "Accepted password*" OR message LIKE "*session closed for user kashyap*"))
          OR (event.dataset == "system.syslog" AND message LIKE "*CMD*soc-lab-persist*"))
    | KEEP @timestamp, process.name, user.name, source.ip, system.auth.sudo.command, message
    | SORT @timestamp

![The sudo command, the logout, then the job running twice](../docs/screenshots/28-persistence-investigation.png)

The login itself is not in this result, because Filebeat stores it in separate fields and leaves `message` empty. I read it from the raw login log instead.

**5. Was anything else changed in the watched places?** Between 00:52:10 and 00:52:30 the only other changes came from `dpkg`, for the test package.

**6. What is still unclear?** The logs show that `kashyap` did it, but not whether it was the real person or someone with a stolen password. In a real case, I would ask them.

## MITRE ATT&CK
| Technique | Evidence | Found by |
|---|---|---|
| T1053.003 Scheduled Task/Job: Cron | A job file was written to `/etc/cron.d` and ran every minute | The rule |
| T1548.003 Sudo and Sudo Caching | `tee` was run through `sudo` | Investigation |
| T1078.003 Valid Accounts: Local Accounts | Login to `kashyap` | Investigation |
| T1021.004 Remote Services: SSH | The login used SSH | Investigation |

The rule is also mapped to T1543.002 (Systemd Service), because it watches that folder. This test did not use it.

## Response
In a real incident, I would:
1. Ask the account owner and the system's admins whether the job was planned.
2. If it was not, save a copy of the job file and anything it runs, then remove the job.
3. Stop any program the job started, and check where it connected to.
4. End the account's sessions and change its password.
5. Look for other ways back in: other scheduled jobs, services, SSH keys, shell startup files and new accounts.
6. Search other machines for the same file name, command and source address.

## False positives
| Harmless cause | How to tell |
|---|---|
| An admin adds or edits a scheduled job | A known admin, a job with a clear purpose, and a request or ticket |
| `systemctl enable` adds links in `/etc/systemd/system` | The program is `systemctl` or `systemd`, close to planned work |
| Snap or a setup tool writes a service file | A known tool, and the same change on every server |

These come from how the tools work. None were seen in the lab: a search over the 24 hours before the rule was made found only the test job.

## Limits
- Only `/etc/cron.d` was tested. Changes to `/etc/crontab`, `crontab -e` and systemd files were not.
- These places are not watched: `/etc/cron.hourly`, `/etc/cron.daily` and similar folders, `/usr/lib/systemd/system`, users' own systemd folders, SSH keys (`authorized_keys`) and shell startup files such as `.bashrc`.
- An attacker who hides the job inside a package is missed, because the rule ignores `dpkg`.
- Changing the script that an existing job runs is missed. Only the job files are watched.
- The alert shows the file name but not what is in it. The analyst has to open the file.
- One edit can make more than one alert, because some editors save in several steps. This was not tested.
- The job was not tested across a restart of the VM. Files in `/etc/cron.d` stay after a restart, so it should keep running.
- The rule does not check whether the change succeeded.
- Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine that was attacked. An attacker with root could change them.

## Files
- Rule: [rules/persistence-cron-systemd.md](../rules/persistence-cron-systemd.md)
- Raw logs: [persistence-auth.log](../sample-logs/persistence-auth.log), [persistence-audit.log](../sample-logs/persistence-audit.log) and [persistence-syslog.log](../sample-logs/persistence-syslog.log)
- Test script: [scripts/persistence-test.sh](../scripts/persistence-test.sh)
