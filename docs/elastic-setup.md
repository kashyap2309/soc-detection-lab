# Elastic and logging setup (soc-ubuntu)

Set up on Dec 25, 2026 on Ubuntu Server 24.04.5 ARM (6 GB memory, 4 cores).

## How logs flow
auditd and Ubuntu's own logs -> Filebeat -> Elasticsearch -> Kibana

All of these run inside the one VM.

## What is installed
| Tool | Version | Job |
|---|---|---|
| Elasticsearch | 9.6.0 | Stores and searches logs |
| Kibana | 9.6.0 | Web page for logs and alerts |
| Filebeat | 9.6.0 | Sends logs to Elasticsearch |
| auditd | Ubuntu package | Records commands and changes to key files |

## Install steps
1. Add Elastic's signing key and the 9.x apt repository.
2. Install Elasticsearch. Copy `configs/elasticsearch/heap.options` to `/etc/elasticsearch/jvm.options.d/`, then start it.
3. Install Kibana, connect it with `kibana-setup` and an enrollment token, add encryption keys with `kibana-encryption-keys generate`, then start it.
4. Install auditd. Copy `configs/auditd/soc-lab.rules` and `configs/auditd/soc-lab-network.rules` to `/etc/audit/rules.d/`, then run `sudo augenrules --load`.
5. Install Filebeat. Copy `configs/filebeat/filebeat.yml` to `/etc/filebeat/`, store the password with `sudo filebeat keystore add ES_PWD`, run `sudo filebeat setup`, then start it.

## Open Kibana from the Mac
Kibana only listens inside the VM, so use an SSH tunnel and keep its window open:

    ssh -L 5601:localhost:5601 kashyap@192.168.64.2

Then open http://localhost:5601 and log in.

## Audit rule keys
| Key | Records |
|---|---|
| identity | Changes to passwd, shadow, group and gshadow |
| privilege | Changes to sudoers |
| persistence | Changes to cron and systemd service files |
| commands | Programs run by logged-in users, including through sudo |
| network | Outgoing connection attempts by logged-in users' programs (added Dec 26, 2026) |

## Test result
`whoami` was run on the VM and found in Kibana with this search:

    event.dataset : "auditd.log" and process.executable : "/usr/bin/whoami"

![Kibana showing the whoami event](screenshots/01-kibana-whoami-event.png)

## Limits
- Filebeat logs in with the main `elastic` admin account. A real setup should use a limited account.
- The logs and the tools that store them are on the same VM. An attacker with root could change both.
- The network audit rules cover logged-in users only, not background services. They do not show whether a connection worked.
- Commands are logged in full, so passwords must never be typed inside a command.
- Memory is tight: about 1.5 GB available with everything running.
