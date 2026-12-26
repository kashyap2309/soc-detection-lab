# Rule: Suspicious account, new user given admin rights

| Setting | Value |
|---|---|
| Kibana rule type | ES\|QL |
| Index pattern | `filebeat-*` |
| Runs every | 1 minute, with 15 minutes of extra look-back |
| Severity / risk score | High / 73 |
| ATT&CK | Persistence (TA0003): Create Account, Local Account (T1136.001) and Account Manipulation, Additional Local or Domain Groups (T1098.007) |

## Query (ES|QL)

    FROM filebeat-* METADATA _id, _index, _version
    | WHERE event.dataset == "system.auth" AND process.name IN ("useradd", "usermod")
    | GROK message "add '%{DATA:added_user}' to group '%{DATA:added_group}'"
    | EVAL account = COALESCE(user.name, added_user)
    | WHERE account IS NOT NULL
    | INLINE STATS created_at = MIN(@timestamp) WHERE user.name IS NOT NULL BY account
    | WHERE added_group == "sudo" AND created_at <= @timestamp
    | EVAL seconds_between = DATE_DIFF("seconds", created_at, @timestamp)
    | WHERE seconds_between <= 900
    | KEEP @timestamp, account, added_group, created_at, seconds_between, process.name, host.name, _id, _index, _version

## How it works
1. Find every `useradd` and `usermod` record in the login log.
2. Get the account name. For a new account it is in `user.name`. For a group change it is only inside the message text, so `GROK` pulls it out.
3. For each account, find when it was created.
4. Show accounts added to the `sudo` group within 15 minutes (900 seconds) of being created. Each one becomes an alert.

## Why it is built this way
- An alert for every new account would be noisy. A new account that quickly gets admin rights is rarer and more serious.
- Each group change writes two lines, one for the group and one for the "shadow group". The pattern matches only the first, so there is one alert, not two.
- The look-back is as long as the time limit, so the rule can see both steps.
- `_id` lets Kibana recognise a record it has already used, so the look-back does not make duplicate alerts.

## Test result
Tested on Dec 26, 2026 with `scripts/account-creation-test.sh create`: one normal account and one account given admin rights made 1 alert, for the admin account. About 20 minutes later there was still 1 alert for that run.

An earlier practice run also made 1 alert, because it was still inside the look-back when the rule was turned on.

The exported Kibana rule is in `account-creation-sudo.kibana.ndjson`. The Sigma version is in `account-creation-sudo.sigma.yml`. It finds any account added to `sudo`, not only a new one, and it has not been converted or tested.
