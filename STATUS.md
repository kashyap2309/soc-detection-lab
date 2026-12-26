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

## How to open Kibana
- Start soc-ubuntu in UTM, then on the Mac run: ssh -L 5601:localhost:5601 kashyap@192.168.64.2
- Keep that window open and go to http://localhost:5601 (user: elastic, password is in Kashyap's own notes)

## Next
- Scenario 2: privilege escalation, in a new chat
- Scenario 3: suspicious Bash commands, in its own chat after that
- At the end of the project: a plain-language interview guide that explains the whole lab (Kashyap asked for this on Dec 26, 2026)
- Keep Ubuntu on 24.04 (do not run do-release-upgrade)

## Not checked yet
- The Sigma version of the brute-force rule has not been converted or tested
- No VM snapshot or copy has been made since the Elastic install

## Decisions
- Ubuntu only for now (decided Dec 25, 2026). Windows, Sysmon and the PowerShell scenario are out of this project; maybe a separate project later
- Suspicious Bash commands replaces the PowerShell scenario (confirmed Dec 26, 2026)
- The unused soc-windows VM and the Windows installer have been removed

## Not started
- The other scenarios, demo
