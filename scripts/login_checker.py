import sys
from datetime import datetime, timedelta

count = 0
failed = 0
accepted = 0
failures = {}
for line in open(sys.argv[1]):
    count = count + 1
    if "Failed password" in line and "sshd[" in line:
        failed = failed + 1
        words = line.split()
        time = datetime.fromisoformat(words[0])
        who = words[-6] + " from " + words[-4]
        failures[who] = failures.get(who, []) + [time]
    if "Accepted password" in line and "sshd[" in line:
        accepted = accepted + 1
        words = line.split()
        time = datetime.fromisoformat(words[0])
        who = words[-6] + " from " + words[-4]
        recent = 0
        for old_time in failures.get(who, []):
            if time - old_time <= timedelta(minutes=10):
                recent = recent + 1
        if recent >= 5:
            print("WARNING:", who, "logged in after", recent, "recent failures")
            print("Login time:", time)
print("Lines read:", count)
print("Failed logins:", failed)
print("Successful logins:", accepted)
