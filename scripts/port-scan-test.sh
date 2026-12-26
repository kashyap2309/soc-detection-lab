#!/bin/bash
# Safe port scan test for the SOC lab. Run it on the Mac.
#   Step 1 is normal activity: soc-ubuntu connects to its own SSH port 20 times (one port).
#   Step 2 is the scan: soc-ubuntu tries ports 20 to 49 on the Mac, once each (30 ports).
# It only checks whether ports are open. It sends no data and changes nothing.
# The addresses and ports are fixed on purpose, so it stays inside the lab.
# It asks for the SSH password.

TARGET="192.168.64.2"
ACCOUNT="kashyap"

BODY='
echo "Start: $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
echo "Step 1: 20 connections to one port (normal)"
for i in $(seq 20); do nc -zn -w 1 192.168.64.2 22; done
sleep 5
echo "Step 2: 1 connection to each of 30 ports (scan)"
result=$(nc -znv -w 1 192.168.64.1 20-49 2>&1)
echo "  refused:   $(echo "$result" | grep -c refused)"
echo "  timed out: $(echo "$result" | grep -c "timed out")"
echo "  open:      $(echo "$result" | grep -c succeeded)"
echo "End:   $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
'

ssh -o StrictHostKeyChecking=yes -o ConnectTimeout=5 "$ACCOUNT@$TARGET" "$BODY"
