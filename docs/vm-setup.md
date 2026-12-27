# VM setup (soc-ubuntu)

How I built the Ubuntu virtual machine on Dec 25, 2026. When it works, go on to [Elastic and logging setup](elastic-setup.md).

![Lab architecture](architecture.svg)

## What you need
| Item | What I used |
|---|---|
| Mac | MacBook Air M3, 16 GB memory, macOS 27.3 |
| VM app | [UTM](https://mac.getutm.app/) 5.0.9 |
| Ubuntu | [Ubuntu Server 24.04.5 for ARM](https://cdimage.ubuntu.com/releases/24.04/release/), file `ubuntu-24.04.5-live-server-arm64.iso` |

Before using the Ubuntu file, check that it is genuine. Run this on the Mac and compare the result with the `SHA256SUMS` file on the download page:

    shasum -a 256 ubuntu-24.04.5-live-server-arm64.iso

## 1. Create the VM in UTM
Click **Create a New Virtual Machine**, then **Virtualize**, then **Linux**.

| Setting | Value | Why |
|---|---|---|
| Memory | 6144 MB | Elasticsearch and Kibana need the room |
| CPU cores | 4 | |
| Use Apple Virtualization | Off | |
| Boot ISO Image | The Ubuntu file | |
| Storage | 60 GB | |
| Shared Directory | Empty | The VM cannot see the Mac's files |
| Name | `soc-ubuntu` | |

UTM's default network setting, **Shared Network**, was kept. The Mac and the VM can reach each other, and the VM can download updates.

## 2. Install Ubuntu
Start the VM and choose **Try or Install Ubuntu Server**. Keep the normal choices except for these:

- **Storage:** use the entire disk, but untick **Set up this disk as an LVM group**. Otherwise Ubuntu may leave part of the disk unused. The warning about erasing the disk means the VM's virtual disk, not the Mac's.
- **Profile:** server name `soc-ubuntu`, username `kashyap`, and a new password.
- **SSH:** tick **Install OpenSSH server**.
- **Extra software:** none.

At the end, choose **Reboot Now**. When it asks you to remove the installation medium, click the disk icon in the VM window, open the CD/DVD entry and choose **Eject**. Then press Enter in the VM.

## 3. Connect from the Mac
In the Mac's Terminal:

    ssh kashyap@192.168.64.2

The address may be different on another machine. Run `ip -4 addr` in the VM to find it.

## 4. Update Ubuntu
In the VM:

    sudo apt update && sudo apt upgrade -y
    sudo reboot

Do not run `do-release-upgrade`. This lab stays on 24.04.

## 5. Check it
Connect again and run:

    lsb_release -d; systemctl --failed; df -h /

My result was Ubuntu 24.04.5, no failed services and a 58 GB disk.

## Backup
Shut the VM down with `sudo poweroff`, then copy `soc-ubuntu.utm` in Finder. My copy matches the original, but I have not tried to start it, and it is on the same Mac.
