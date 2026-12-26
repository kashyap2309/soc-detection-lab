# Project status (last updated: Dec 26, 2026)

## Done
- Private GitHub repo created: kashyap2309/soc-detection-lab
- Downloaded and checksum-verified: UTM, Ubuntu Server 24.04.5 ARM (in SOC-Lab/installers)
- Mac folders created: installers, vms, github
- UTM 5.0.9 installed in /Applications (checksum matches the official GitHub release, Apple notarized, opens)
- Ubuntu VM built: soc-ubuntu in SOC-Lab/vms (6 GB memory, 4 cores, 60 GB disk, 58 GB usable, no LVM)
- Ubuntu 24.04.5 updated on Dec 25, 2026, no failed services
- SSH from Mac Terminal works: ssh kashyap@192.168.64.2 (address may change)
- Mac folder github/soc-detection-lab is linked to the private GitHub repo and backed up
- Elasticsearch, Kibana and Filebeat 9.6.0 installed on soc-ubuntu, all running (2 GB Elasticsearch heap)
- auditd running with 11 lab rules (keys: identity, privilege, persistence, commands)
- Audit, login and system logs reach Elastic; a test `whoami` command was found in Kibana
- Setup guide: docs/elastic-setup.md. Settings copies: configs/
- All four services came back by themselves after a VM restart (checked Dec 26, 2026)
- Scenario 1, brute-force logins: test, rule, alert, investigation and report done (reports/01-ssh-brute-force.md)
- Kibana rule "SSH brute-force: many failed logins from one address" is enabled and made an alert in testing. Exported to rules/ssh-brute-force.kibana.ndjson
- Throwaway account `labuser` deleted from soc-ubuntu after the test (reported by Kashyap)
- VM backup copy made while the VM was off: vms/soc-ubuntu-backup-2026-12-26.utm
- Scenario 2, privilege escalation: test, rule, alert, investigation and report done (reports/02-privilege-escalation.md)
- Kibana rule "Privilege escalation: root shell started by find, vim or awk" is enabled and made 1 High alert in testing. Exported to rules/privesc-root-shell.kibana.ndjson
- `labuser` and its weak sudo rule deleted from soc-ubuntu after the test (checked from the command output)
- Scenario 3, suspicious Bash commands: test, rule, alert, investigation and report done (reports/03-suspicious-bash.md)
- Kibana rule "Suspicious Bash: Base64 text decoded into a shell" is enabled and made 1 Medium alert in testing, with no duplicates. Exported to rules/suspicious-bash-base64.kibana.ndjson
- Scenario 4, suspicious account creation: test, rule, alert, investigation and report done (reports/04-suspicious-account-creation.md)
- Kibana rule "Suspicious account: new user given admin rights" is enabled and made 1 High alert per test run, with no duplicates. Exported to rules/account-creation-sudo.kibana.ndjson
- Test accounts `labnormal` and `labadmin` deleted from soc-ubuntu after the test (checked from the command output)

## How to open Kibana
- Start soc-ubuntu in UTM, then on the Mac run: ssh -L 5601:localhost:5601 kashyap@192.168.64.2
- Keep that window open and go to http://localhost:5601 (user: elastic, password is in Kashyap's own notes)

## Next
- Scenario 5: unusual network activity, in a new chat. The current audit rules do not record network connections, so check what logging it needs first
- At the end of the project: a plain-language interview guide that explains the whole lab (Kashyap asked for this on Dec 26, 2026)
- Keep Ubuntu on 24.04 (do not run do-release-upgrade)

## Not checked yet
- The Sigma versions of all four rules have not been converted or tested
- The privilege escalation rule was tested with `find` only, not `vim` or `awk`
- The suspicious Bash rule was tested with `bash` only, not `dash`
- The account creation rule was tested with `useradd` and `usermod` only, not `adduser` or `gpasswd`
- The VM backup copy matches the original but has not been test-started. It is on the same Mac disk

## Decisions
- Ubuntu only for now (decided Dec 25, 2026). Windows, Sysmon and the PowerShell scenario are out of this project; maybe a separate project later
- Suspicious Bash commands replaces the PowerShell scenario (confirmed Dec 26, 2026)
- The unused soc-windows VM and the Windows installer have been removed

## Not started
- Scenarios 5 (unusual network activity) and 6 (persistence), Python helper, demo
