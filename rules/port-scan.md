# Rule: Network scan, many ports tried on one address

| Setting | Value |
|---|---|
| Kibana rule type | Threshold |
| Index pattern | `filebeat-*` |
| Group by | `host.name` and `auditd.log.laddr` (the address being contacted) |
| Threshold | 15 or more connections, with 15 or more different values of `auditd.log.lport` (the port) |
| Runs every | 1 minute, with 5 minutes of extra look-back |
| Severity / risk score | Medium / 47 |
| ATT&CK | Discovery (TA0007), Network Service Discovery (T1046) |

## Logging it needs
The first lab audit rules did not record network connections. `configs/auditd/soc-lab-network.rules` adds two rules, one for IPv4 and one for IPv6. They record each `connect` call made by a logged-in user's programs.

## Query (KQL)

    event.dataset : "auditd.log" and auditd.log.record_type : "SOCKADDR" and auditd.log.saddr_fam : ("inet" or "inet6")

## How it works
1. auditd writes several records for each connection. The `SOCKADDR` record holds the address and port.
2. The rule groups those records by machine and by the address being contacted.
3. It makes an alert when one address was tried on 15 or more different ports.

## Why it is built this way
- It counts different ports, not only connections. Normal programs often connect to one port many times.
- Fifteen is a starting guess. It is well above the 1 port in the normal test and half of the 30 ports in the scan. It has not been tuned on real daily use.
- The program name is in a different record (`SYSCALL`), so the alert does not show it. The two records share an event number, `auditd.log.sequence`, which the investigation search uses to join them.

## Test result
Tested on Dec 26, 2026 with `scripts/port-scan-test.sh`:

| Activity | Connections | Different ports | Alert |
|---|---|---|---|
| Normal: soc-ubuntu to its own SSH port | 20 | 1 | No |
| Scan: soc-ubuntu to the Mac, ports 20 to 49 | 30 | 30 | Yes, 1 |

The alert came about 34 seconds after the scan. Nine minutes later there was still 1 alert.

The exported Kibana rule is in `port-scan.kibana.ndjson`. The Sigma version is in `port-scan.sigma.yml`. It has not been converted or tested.
