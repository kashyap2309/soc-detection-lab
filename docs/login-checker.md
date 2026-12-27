# Login checker

A small Python script that reads an Ubuntu login log (`auth.log`) and answers one question: did someone guess a password over SSH and get in?

The brute-force rule in Kibana spots many failed logins, but it does not say whether the attacker got in ([report 1](../reports/01-ssh-brute-force.md) lists this as a limit). This script does that check.

## How to run it
From the project folder:

    python3 scripts/login_checker.py sample-logs/ssh-bruteforce-auth.log

It needs only Python 3 (tested with 3.9.6 on macOS). There is nothing to install. It only reads the log and never changes it.

## How it works
1. It goes through the log one line at a time.
2. It keeps SSH lines that say "Failed password" or "Accepted password".
3. For each failure, it saves the time under the account and address.
4. When a login works, it counts that account's failures from the same address in the last 10 minutes.
5. If there are 5 or more, it prints a warning.

## Test results (Dec 26, 2026)
| Log | Failed | Successful | Warning |
|---|---|---|---|
| ssh-bruteforce-auth.log | 20 | 1 | Yes: `labuser`, 10 recent failures |
| The other five login logs in sample-logs | 0 each | 1 each | No |
| tests/made-up-auth.log | 14 | 3 | Yes: `five` only |

The brute-force result matches report 1. The other 10 failures came from an earlier test, 16 minutes before.

`tests/made-up-auth.log` is invented. It checks 4 failures (no warning), 5 old failures (no warning), exactly 5 recent failures (warning), and a `sudo` search for "Failed password" (not counted).

**A mistake found by testing:** the first version counted that `sudo` search as a failed login, because `sudo` writes its commands to the same log. The script now accepts only lines from `sshd`.

## Limits
- It misses an attacker who uses many addresses or accounts, or who waits more than 10 minutes between groups of tries.
- It sees password logins only. A login with an SSH key after many failures gives no warning.
- If the log shortens repeats to "message repeated 3 times", it counts them as 1.
- It needs the time format used by Ubuntu 24.04. Older logs that start like `Jan  1 12:00:00` stop it with an error.
- It looks for the name `sshd`. Systems that log SSH logins as `sshd-session` are not covered.
- A warning is a reason to investigate, not proof. Someone who forgot their password can also cause one.
