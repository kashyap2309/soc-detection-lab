#!/bin/bash
# Safe account creation test for the SOC lab. Run it on the Mac.
#   create   Step 1 makes a normal account (labnormal).
#            Step 2 makes an account and gives it admin rights (labadmin).
#   cleanup  Deletes those two accounts, only if they carry this lab's label.
# The accounts have no password, so nobody can log in to them with one.
# The target and account names are fixed on purpose. It asks for the SSH and sudo passwords.

TARGET="192.168.64.2"
ACCOUNT="kashyap"

CREATE='
for name in labnormal labadmin; do
  if getent passwd "$name" >/dev/null; then echo "$name already exists. Run cleanup first."; exit 1; fi
done
sudo -v || exit 1
echo "Start: $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
echo "Step 1: normal account, no admin rights"
sudo useradd -m -s /bin/bash -c "SOC lab test" labnormal || exit 1
sleep 5
echo "Step 2: account that is then given admin rights"
sudo useradd -m -s /bin/bash -c "SOC lab test" labadmin || exit 1
sleep 2
sudo usermod -aG sudo labadmin || exit 1
echo "End:   $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
id labnormal
id labadmin
'

CLEANUP='
sudo -v || exit 1
for name in labnormal labadmin; do
  label=$(getent passwd "$name" | cut -d: -f5)
  if [ -z "$label" ]; then echo "$name: not found"
  elif [ "$label" != "SOC lab test" ]; then echo "$name: not made by this test, left alone"
  else sudo userdel -r "$name" 2>/dev/null; getent passwd "$name" >/dev/null && echo "$name: STILL THERE" || echo "$name: deleted"
  fi
done
echo "sudo group: $(getent group sudo)"
'

case "$1" in
  create)  BODY="$CREATE" ;;
  cleanup) BODY="$CLEANUP" ;;
  *) echo "Usage: $0 create|cleanup"; exit 1 ;;
esac

ssh -t -o StrictHostKeyChecking=yes -o ConnectTimeout=5 "$ACCOUNT@$TARGET" "$BODY"
