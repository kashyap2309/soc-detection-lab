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
Build the VM first: [VM setup](vm-setup.md). Run these commands in the VM, except where it says Mac.

I created the settings files by pasting them in. The `scp` and `install` commands below do the same job from this project's `configs` folder, but I have not run them.

**1. Copy the settings files.** On the Mac, from the project folder:

    scp -r configs kashyap@192.168.64.2:~/

**2. Add Elastic's signing key and download list.**

    curl -fsSL https://artifacts.elastic.co/GPG-KEY-elasticsearch | sudo gpg --dearmor -o /usr/share/keyrings/elasticsearch-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/elasticsearch-keyring.gpg] https://artifacts.elastic.co/packages/9.x/apt stable main" | sudo tee /etc/apt/sources.list.d/elastic-9.x.list

**3. Install Elasticsearch.** It prints a password for the `elastic` user. Save it in a password manager.

    sudo apt-get update && sudo apt-get install -y elasticsearch=9.6.0
    sudo install -m 644 ~/configs/elasticsearch/heap.options /etc/elasticsearch/jvm.options.d/heap.options
    sudo systemctl daemon-reload && sudo systemctl enable --now elasticsearch

Check it. The answer should include `"number" : "9.6.0"`:

    sudo curl --cacert /etc/elasticsearch/certs/http_ca.crt -u elastic https://localhost:9200

**4. Install Kibana.** Run the encryption keys command only once.

    sudo apt-get install -y kibana=9.6.0
    sudo /usr/share/kibana/bin/kibana-setup --enrollment-token "$(sudo /usr/share/elasticsearch/bin/elasticsearch-create-enrollment-token -s kibana)"
    sudo /usr/share/kibana/bin/kibana-encryption-keys generate -q | sudo tee -a /etc/kibana/kibana.yml > /dev/null
    sudo systemctl enable --now kibana

**5. Install auditd and load the rules.** The last command should print 13.

    sudo apt-get install -y auditd
    sudo install -m 640 ~/configs/auditd/soc-lab.rules ~/configs/auditd/soc-lab-network.rules /etc/audit/rules.d/
    sudo augenrules --load
    sudo auditctl -l | wc -l

**6. Install Filebeat.** Paste the `elastic` password when `keystore add` asks for it.

    sudo apt-get install -y filebeat=9.6.0
    sudo install -m 600 ~/configs/filebeat/filebeat.yml /etc/filebeat/filebeat.yml
    sudo filebeat keystore create
    sudo filebeat keystore add ES_PWD
    sudo filebeat test config; sudo filebeat test output
    sudo filebeat setup
    sudo systemctl enable --now filebeat

**7. Check that all four are running.** It should print `active` four times.

    systemctl is-active elasticsearch kibana auditd filebeat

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
