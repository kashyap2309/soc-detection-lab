#!/bin/bash
# Safe brute-force test for the SOC lab.
# Sends 10 failed SSH logins to the throwaway account "labuser" on soc-ubuntu.
# The target and account are fixed on purpose, and every password is a made-up wrong one.

TARGET="192.168.64.2"
ACCOUNT="labuser"
TRIES=10

# ssh runs this script again to get a password. Hand back the wrong one.
if [ -n "$LAB_WRONG_PASSWORD" ]; then
  echo "$LAB_WRONG_PASSWORD"
  exit 0
fi

SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
failed=0

echo "Start: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
for i in $(seq 1 "$TRIES"); do
  result=$(LAB_WRONG_PASSWORD="wrong-lab-guess-$i" SSH_ASKPASS="$SELF" SSH_ASKPASS_REQUIRE=force \
    ssh -n -o PubkeyAuthentication=no -o PreferredAuthentications=password \
        -o NumberOfPasswordPrompts=1 -o StrictHostKeyChecking=yes -o ConnectTimeout=5 \
        "$ACCOUNT@$TARGET" true 2>&1)
  if echo "$result" | grep -q "Permission denied"; then
    failed=$((failed + 1))
    echo "Try $i: login refused (expected)"
  else
    echo "Try $i: unexpected result: $result"
  fi
done
echo "End:   $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "$failed of $TRIES logins were refused"
