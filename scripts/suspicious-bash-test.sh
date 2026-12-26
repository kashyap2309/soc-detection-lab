#!/bin/bash
# Safe suspicious Bash test for the SOC lab.
# Step 1 decodes a harmless Base64 word (normal use).
# Step 2 decodes a hidden command and passes it straight to Bash (attacker trick).
# The hidden command only runs: whoami; id; uname -a
# The target and account are fixed on purpose. Nothing on the VM is changed.

TARGET="192.168.64.2"
ACCOUNT="kashyap"

ssh -T -o StrictHostKeyChecking=yes -o ConnectTimeout=5 "$ACCOUNT@$TARGET" /bin/bash -s <<'REMOTE'
echo "Start: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

echo "Step 1: normal use of base64"
echo "aGVsbG8gbGFi" | base64 -d
echo
sleep 5

echo "Step 2: hidden command decoded and passed to bash"
echo "d2hvYW1pOyBpZDsgdW5hbWUgLWE=" | base64 -d | bash
echo "End:   $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
REMOTE
