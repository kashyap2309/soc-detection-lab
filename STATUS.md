# Project status (last updated: Dec 26, 2026)

## Done
- GitHub repo created: kashyap2309/soc-detection-lab (made public on Dec 26, 2026)
- Downloaded and checksum-verified: UTM, Ubuntu Server 24.04.5 ARM (in SOC-Lab/installers)
- Mac folders created: installers, vms, github
- UTM 5.0.9 installed in /Applications (checksum matches the official GitHub release, Apple notarized, opens)
- Ubuntu VM built: soc-ubuntu in SOC-Lab/vms (6 GB memory, 4 cores, 60 GB disk, 58 GB usable, no LVM)
- Ubuntu 24.04.5 updated on Dec 25, 2026, no failed services
- SSH from Mac Terminal works: ssh kashyap@192.168.64.2 (address may change)
- Mac folder github/soc-detection-lab is linked to the GitHub repo and backed up
- Elasticsearch, Kibana and Filebeat 9.6.0 installed on soc-ubuntu, all running (2 GB Elasticsearch heap)
- auditd running with 11 lab rules (keys: identity, privilege, persistence, commands)
- Audit, login and system logs reach Elastic; a test `whoami` command was found in Kibana
- Setup guide: docs/elastic-setup.md. Settings copies: configs/
- All four services came back by themselves after a VM restart (checked Dec 26, 2026)
- Scenario 1, brute-force logins: test, rule, alert, investigation and report done (reports/01-ssh-brute-force.md)
- Kibana rule "SSH brute-force: many failed logins from one address" is enabled and made an alert in testing. Exported to rules/ssh-brute-force.kibana.ndjson
- Throwaway account `labuser` deleted from soc-ubuntu after the test (reported by Kashyap)
- First VM backup copy made while the VM was off: vms/soc-ubuntu-backup-2026-12-26.utm. Its disk was last written at 11:32 on Dec 26, 2026, before scenario 2, so it is older than the current VM
- Scenario 2, privilege escalation: test, rule, alert, investigation and report done (reports/02-privilege-escalation.md)
- Kibana rule "Privilege escalation: root shell started by find, vim or awk" is enabled and made 1 High alert in testing. Exported to rules/privesc-root-shell.kibana.ndjson
- `labuser` and its weak sudo rule deleted from soc-ubuntu after the test (checked from the command output)
- Scenario 3, suspicious Bash commands: test, rule, alert, investigation and report done (reports/03-suspicious-bash.md)
- Kibana rule "Suspicious Bash: Base64 text decoded into a shell" is enabled and made 1 Medium alert in testing, with no duplicates. Exported to rules/suspicious-bash-base64.kibana.ndjson
- Scenario 4, suspicious account creation: test, rule, alert, investigation and report done (reports/04-suspicious-account-creation.md)
- Kibana rule "Suspicious account: new user given admin rights" is enabled and made 1 High alert per test run, with no duplicates. Exported to rules/account-creation-sudo.kibana.ndjson
- Test accounts `labnormal` and `labadmin` deleted from soc-ubuntu after the test (checked from the command output)
- Network logging added: 2 more auditd rules (key: network) in configs/auditd/soc-lab-network.rules. They record outgoing connections by logged-in users' programs
- Scenario 5, unusual network activity: test, rule, alert, investigation and report done (reports/05-unusual-network-activity.md)
- Kibana rule "Network scan: many ports tried on one address" is enabled and made 1 Medium alert in testing, with no duplicates. Exported to rules/port-scan.kibana.ndjson

- Scenario 6, persistence: test, rule, alert, investigation and report done (reports/06-persistence.md). No new logging was needed
- Kibana rule "Persistence: cron or systemd file changed by hand" is enabled and made 1 Medium alert in testing, with no duplicates. Exported to rules/persistence-cron-systemd.kibana.ndjson
- Test job, test package and log copies deleted from soc-ubuntu after the test (checked from the command output)
- All 13 audit rules, including the network ones, and all four services were active after a VM start (checked Dec 26, 2026)
- Python helper: scripts/login_checker.py warns when an SSH login works after 5 or more failures in 10 minutes. Gave the expected results on all six login logs and on a made-up test log (tests/made-up-auth.log). Guide and limits: docs/login-checker.md

- Architecture diagram done: docs/architecture.svg (and .png)
- Setup guide done: docs/vm-setup.md (new) and docs/elastic-setup.md (now has the real commands)
- README written. Sysmon removed from the README and the GitHub repo description
- Demo video script written. Recording is on hold (Kashyap's choice, Dec 26, 2026)
- Final check done on Dec 26, 2026: no passwords, keys, email addresses or public IP addresses found in the files or screenshots. All links between files work, the test scripts pass a syntax check, and the login checker gives the expected results
- New VM backup copy made on Dec 26, 2026 while the VM was off, after all six scenarios: vms/soc-ubuntu-backup-2026-12-26-final.utm. Its disk file matched the VM's by checksum when it was made
- Project files copied into one folder on the Mac: Documents/SOC-Lab-Project (this repo, resume, interview guide, video script and all 42 screenshots). The VM is not in it. The originals were left in place
- GitHub profile page published on Dec 26, 2026: github.com/kashyap2309 (repo kashyap2309/kashyap2309)

## How to open Kibana
- Start soc-ubuntu in UTM, then on the Mac run: ssh -L 5601:localhost:5601 kashyap@192.168.64.2
- Keep that window open and go to http://localhost:5601 (user: elastic, password is in Kashyap's own notes)

## Next
Two things are pending:
1. Record the demo video
2. After the video, put a VM backup on Kashyap's external hard drive

Notes:
- Remove UTM and the VMs only after both are done and the backup has been test-started
- The OverTheWire Bandit games and edits to that repo will be a separate project
- Sigma conversion is skipped (decided Dec 26, 2026)
- Before recording: rehearse the brute-force test, then record it
- Keep Ubuntu on 24.04 (do not run do-release-upgrade)

## Not checked yet
- The Sigma versions of all six rules have not been converted or tested
- The privilege escalation rule was tested with `find` only, not `vim` or `awk`
- The suspicious Bash rule was tested with `bash` only, not `dash`
- The account creation rule was tested with `useradd` and `usermod` only, not `adduser` or `gpasswd`
- The port scan rule was tested with `nc` over IPv4 only, not IPv6 or `nmap`
- The persistence rule was tested with a file in /etc/cron.d only, not crontab or systemd files. SSH keys and shell startup files are not watched
- scripts/persistence-test.sh was fixed after its last run, so it no longer shows job lines from an earlier run. The fixed version has only had a syntax check
- The extra log volume from the network audit rules was not measured
- Neither VM backup copy has been test-started. Both are on the same Mac disk as the VM, so they would not survive a disk failure

- The login checker was only run on the Mac with Python 3.9.6, not on soc-ubuntu or on a full-size log

- The setup guide has not been followed from start to finish on a new VM. Its `scp` and `install` copy commands have not been run
- The brute-force test has not been run since `labuser` was deleted, so the live alert for the video is not proven

## Decisions
- Ubuntu only for now (decided Dec 25, 2026). Windows, Sysmon and the PowerShell scenario are out of this project; maybe a separate project later
- Suspicious Bash commands replaces the PowerShell scenario (confirmed Dec 26, 2026)
- The unused soc-windows VM and the Windows installer have been removed

## On hold
- Recording the demo video
