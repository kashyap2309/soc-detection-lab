#!/bin/bash
# Safe persistence test for the SOC lab. Run it on the Mac.
#   create   Step 1 is normal activity: a tiny package puts a file in /etc/cron.d.
#            The file holds only a comment, so it runs nothing.
#            Step 2 is the persistence: a file is written by hand into /etc/cron.d.
#            Its job writes one harmless line to the system log every minute.
#   cleanup  Deletes the job file and the package, only if they are this lab's.
# The target and names are fixed on purpose. It asks for the SSH and sudo passwords.

TARGET="192.168.64.2"
ACCOUNT="kashyap"

CREATE='
umask 022
job=/etc/cron.d/soc-lab-persist
if [ -e "$job" ] || dpkg -s soc-lab-normal >/dev/null 2>&1; then echo "Test files already exist. Run cleanup first."; exit 1; fi
sudo -v || exit 1
work=$(mktemp -d) || exit 1
mkdir -p "$work/pkg/DEBIAN" "$work/pkg/etc/cron.d"
echo "# SOC lab test. This file runs nothing." > "$work/pkg/etc/cron.d/soc-lab-normal"
printf "Package: soc-lab-normal\nVersion: 1.0\nArchitecture: all\nMaintainer: SOC lab <lab@localhost>\nDescription: SOC lab test package\n" > "$work/pkg/DEBIAN/control"
dpkg-deb --root-owner-group --build "$work/pkg" "$work/soc-lab-normal.deb" >/dev/null || { rm -rf "$work"; exit 1; }
echo "Start: $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
echo "Step 1: a package adds a file to /etc/cron.d (normal)"
sudo dpkg -i "$work/soc-lab-normal.deb" >/dev/null || { rm -rf "$work"; exit 1; }
rm -rf "$work"
sleep 5
echo "Step 2: a scheduled job is written by hand (persistence)"
printf "# SOC lab test\n* * * * * root /usr/bin/logger -t soc-lab-persist \"SOC lab persistence test\"\n" | sudo tee "$job" >/dev/null || exit 1
since="@$(date +%s)"
echo "Written: $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
ls -l /etc/cron.d/soc-lab-*
echo "Waiting for the job to run by itself (up to 2 minutes)..."
for i in $(seq 26); do
  ran=$(sudo journalctl -q -t soc-lab-persist --since "$since" --no-pager)
  [ -n "$ran" ] && break
  sleep 5
done
echo "${ran:-The job did NOT run}"
echo "End:   $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
'

CLEANUP='
job=/etc/cron.d/soc-lab-persist
sudo -v || exit 1
echo "Cleanup: $(date -u "+%Y-%m-%d %H:%M:%S UTC")"
if [ ! -e "$job" ]; then echo "job file: not found"
elif ! grep -q "^# SOC lab test" "$job"; then echo "job file: not made by this test, left alone"
else sudo rm "$job"; [ -e "$job" ] && echo "job file: STILL THERE" || echo "job file: deleted"
fi
if dpkg -s soc-lab-normal >/dev/null 2>&1; then
  sudo dpkg -P soc-lab-normal >/dev/null
  dpkg -s soc-lab-normal >/dev/null 2>&1 && echo "package: STILL THERE" || echo "package: deleted"
else echo "package: not found"
fi
echo "Files left in /etc/cron.d:"
ls -l /etc/cron.d
'

case "$1" in
  create)  BODY="$CREATE" ;;
  cleanup) BODY="$CLEANUP" ;;
  *) echo "Usage: $0 create|cleanup"; exit 1 ;;
esac

ssh -t -o StrictHostKeyChecking=yes -o ConnectTimeout=5 "$ACCOUNT@$TARGET" "$BODY"
