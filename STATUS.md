# Project status (last updated: Dec 25, 2026)

## Done
- Private GitHub repo created: kashyap2309/soc-detection-lab
- Downloaded and checksum-verified: UTM, Ubuntu Server 24.04.5 ARM (in SOC-Lab/installers)
- Mac folders created: installers, vms, github
- UTM 5.0.9 installed in /Applications (checksum matches the official GitHub release, Apple notarized, opens)
- Ubuntu VM built: soc-ubuntu in SOC-Lab/vms (6 GB memory, 4 cores, 60 GB disk, 58 GB usable, no LVM)
- Ubuntu 24.04.5 updated on Dec 25, 2026, no failed services
- SSH from Mac Terminal works: ssh kashyap@192.168.64.2 (address may change)
- Mac folder github/soc-detection-lab is linked to the private GitHub repo and backed up

## Next
- Keep Ubuntu on 24.04 (do not run do-release-upgrade)
- Install Elastic and auditd on soc-ubuntu

## Decisions
- Ubuntu only for now (decided Dec 25, 2026). Windows, Sysmon and the PowerShell scenario are out of this project; maybe a separate project later
- Suggested replacement for the PowerShell scenario: suspicious Bash commands (not confirmed yet)
- The unused soc-windows VM and the Windows installer have been removed

## Not started
- Elastic, auditd, detections, reports, demo
