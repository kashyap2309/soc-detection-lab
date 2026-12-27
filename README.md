# SOC detection lab

A small security monitoring lab on my MacBook. I run safe attack tests on an Ubuntu virtual machine, detect them with my own rules in Elastic, investigate each alert, and write an incident report.

- **6 attack scenarios**, each with a test, a rule, an alert, an investigation and a report
- **6 Kibana detection rules**, mapped to MITRE ATT&CK
- **1 Python script** that finds SSH logins that worked after many failures

**Tools:** Elasticsearch, Kibana and Filebeat 9.6.0, auditd, Ubuntu Server 24.04, UTM, Python, Bash, MITRE ATT&CK

## How it works
![Architecture: test scripts on the Mac act on the Ubuntu VM, the logs go through Filebeat to Elasticsearch, Kibana rules raise alerts, and I investigate them in the browser](docs/architecture.svg)

1. A script on the Mac runs a safe test on the VM over SSH.
2. auditd and Ubuntu's own logs record what happened.
3. Filebeat sends the logs to Elasticsearch.
4. The Kibana rules search the logs every minute and raise alerts.
5. I investigate the alert and write the report.

## The six scenarios
| Scenario | What the rule looks for | ATT&CK | Severity | Time to alert | Report |
|---|---|---|---|---|---|
| SSH brute-force | 5 or more failed logins from one address | [T1110.001](https://attack.mitre.org/techniques/T1110/001/) | Medium | 43 s | [Report 1](reports/01-ssh-brute-force.md) |
| Privilege escalation | A root shell started by `find`, `vim` or `awk` | [T1548.003](https://attack.mitre.org/techniques/T1548/003/) | High | 28 s | [Report 2](reports/02-privilege-escalation.md) |
| Suspicious Bash | Base64 text decoded straight into a shell | [T1059.004](https://attack.mitre.org/techniques/T1059/004/) | Medium | 12 s | [Report 3](reports/03-suspicious-bash.md) |
| Account creation | A new account given admin rights within 15 minutes | [T1136.001](https://attack.mitre.org/techniques/T1136/001/), [T1098.007](https://attack.mitre.org/techniques/T1098/007/) | High | 13 s | [Report 4](reports/04-suspicious-account-creation.md) |
| Port scan | 15 or more ports tried on one address | [T1046](https://attack.mitre.org/techniques/T1046/) | Medium | 34 s | [Report 5](reports/05-unusual-network-activity.md) |
| Persistence | A scheduled job or service file changed by hand | [T1053.003](https://attack.mitre.org/techniques/T1053/003/) | Medium | 16 s | [Report 6](reports/06-persistence.md) |

"Time to alert" is from one test each, counted from the moment the activity matched the rule. Each test raised one alert for the attack. In scenarios 2 to 6, the test also included similar normal activity, which raised none.

## Example: from alert to answer
In scenario 1, the alert said that one address had failed to log in many times. It did not say whether the attacker got in, so I searched all SSH logins from that address:

![Kibana search showing failed logins followed by one success](docs/screenshots/05-investigation-success-after-failures.png)

After 10 failures, the last login worked. I raised the severity from Medium to High, then checked which commands were run. That gap in the rule is also why I made the [login checker](docs/login-checker.md).

## What I learned
- **Simple rules can be noisy.** One normal SSH login started 22 root shells, most likely from Ubuntu's welcome message. Linking two related events worked better than alerting on every root shell.
- **Check your own searches.** One search counted its own `sudo` command as a login. I found the mistake and corrected the result ([report 4](reports/04-suspicious-account-creation.md)).
- **Know what the logs leave out.** auditd showed that a hidden command ran, but not its full text ([report 3](reports/03-suspicious-bash.md)).

## Limits
- This is a small private lab with one VM. Normal daily use was not measured, so the false positive rate is unknown.
- The logs are stored on the machine being attacked. A real setup would send them somewhere else.
- The rules have gaps, which each report lists.
- Each rule also has a Sigma version, but those have not been converted or tested.
- The lab covers Linux only.

## Try it
1. [Build the VM](docs/vm-setup.md).
2. [Install Elastic, auditd and Filebeat](docs/elastic-setup.md).
3. Import the `.ndjson` files from [rules](rules) on Kibana's Detection rules page.
4. Run a test from [scripts](scripts). Read it first, because the address and account names are fixed. Use these scripts only on your own lab machine.

The Python script works without the lab:

    python3 scripts/login_checker.py sample-logs/ssh-bruteforce-auth.log

## What is in each folder
| Folder | Contents |
|---|---|
| [reports](reports) | Six incident reports with timelines, false positives and limits |
| [rules](rules) | Each rule explained, plus its Kibana export and Sigma version |
| [scripts](scripts) | Six test scripts and the login checker |
| [sample-logs](sample-logs) | Real logs from the tests |
| [configs](configs) | Settings for auditd, Filebeat and Elasticsearch |
| [docs](docs) | Setup guides, the diagram and screenshots |
| [tests](tests) | A made-up log for testing the login checker |
