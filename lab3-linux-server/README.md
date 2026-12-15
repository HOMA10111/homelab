# Lab 3 – Ubuntu Server: SSH keys, users, nginx, ufw, logs, cron

A Linux server in the same LabNet network as the domain from labs 1 and 2. I set it up
over SSH from my own PC, locked SSH down to keys only, made a group folder with Linux
permissions, put nginx behind ufw, went through the logs and added a backup job in cron.
Commands are in [lab3-commands.sh](lab3-commands.sh).

## Setup

- SRV01 – Ubuntu Server 26.04 LTS, 2 CPU, 2 GB RAM, 20 GB disk
- Static IP 10.10.10.20/24, gateway 10.10.10.1, DNS 10.10.10.10 (DC01) and 1.1.1.1, search domain lab.local
- OpenSSH server installed during setup
- Port forwarding on the LabNet NAT network, so I can reach the VM from my PC:
  - 127.0.0.1:2222 -> 10.10.10.20:22 (SSH)
  - 127.0.0.1:8080 -> 10.10.10.20:80 (HTTP)

![ip and ping](screenshots/01-ip-and-ping.png)

## What I did

1. **SSH with a key.** Made an ed25519 key on Windows only for the lab, copied the public key
   to `~/.ssh/authorized_keys` and added a `Host srv01` entry to `~/.ssh/config`, so
   `ssh srv01` is enough.

![key login](screenshots/02-ssh-key-login.png)

2. **SSH hardening.** `/etc/ssh/sshd_config.d/01-hardening.conf` with
   `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`.
   Checked the config with `sshd -t` before restarting, and kept the old session open while
   testing from a second window. Without the key the server only answers
   `Permission denied (publickey)`.

![sshd -T](screenshots/03-sshd-hardening.png)
![password login denied](screenshots/04-password-login-denied.png)

3. **Updates and time zone.** `apt update && apt upgrade`, reboot, time zone Europe/Warsaw
   so the log times match mine.

4. **Users, groups, permissions.** Groups `ksiegowosc` and `it`, users `anowak` and
   `jwisniewski`. Folder `/srv/ksiegowosc` owned by `root:ksiegowosc` with mode `2770`:
   the group can work in it, nobody else can even list it, and the setgid bit makes new
   files get the `ksiegowosc` group. Tested with `sudo -u`.

![users](screenshots/05-users-and-groups.png)
![permissions](screenshots/06-folder-permissions.png)

5. **nginx.** Installed it, put a simple index page and opened it from my PC through the
   port forward.

![nginx](screenshots/07-nginx-status.png)
![page](screenshots/08-page-in-browser.png)

6. **ufw.** Default deny incoming, allow outgoing, allow OpenSSH and Nginx HTTP. OpenSSH
   was allowed before `ufw enable` so I didn't cut my own session. Then I removed the HTTP
   rule to check that the page really stops working, and added it back.

![ufw status](screenshots/09-ufw-status.png)
![page blocked](screenshots/10-page-blocked.png)

7. **Logs.** Looked at what each part writes:
   - `/var/log/ufw.log` – the blocked packets from my test (`[UFW BLOCK] ... DPT=80 SYN`)
   - `journalctl -u ssh` – `Accepted publickey` logins and the refused attempt without a key
   - `/var/log/nginx/access.log` – requests with status codes (200, 304, 404 for favicon)

![ufw log](screenshots/11-ufw-log.png)
![ssh log](screenshots/12-ssh-log.png)
![nginx log](screenshots/13-nginx-access-log.png)

8. **Backup with cron.** Script `/usr/local/bin/backup-ksiegowosc.sh` makes a tar.gz of the
   folder into `/backup` (mode 700) and deletes archives older than 7 days. Ran it by hand,
   checked the archive with `tar -tzf`, tested cron every 2 minutes, then set it to 02:00.

![backup](screenshots/14-backup-script.png)
![cron](screenshots/15-cron.png)

## Problems I ran into

- Notepad saved `~/.ssh/config` as `config.txt`, so `ssh srv01` didn't work until I renamed it.
- Pasting many lines while `sudo` was asking for a password mixed the lines up. Pasting
  small blocks works better.
- Clicking in the Windows console turned on "Select" mode and paused the apt output.
- `sudo tar -tzf /backup/ksiegowosc-*.tar.gz` failed: the `*` is expanded by my own shell
  as user anton, and anton can't read `/backup`. Using the full name (or `sudo sh -c`) works.
- `ls /srv/ksiegowosc` as anton gave Permission denied too, which is correct since anton is
  not in the group.

## Notes for myself

- Servers get static IPs, clients use DHCP.
- `apt update` refreshes the package list, `apt upgrade` installs the new versions.
- Files in `sshd_config.d` are read in order and the first value wins, so my file starts with 01.
- `systemctl start` starts a service now, `enable` starts it at boot.
- New files get `rw-r--r--` because of umask 022. For a real shared folder I'd use umask 002 or ACLs.
- Website not working: check `systemctl status`, `ss -tlnp`, `ufw status` and the logs, in that order.
- A backup only counts if you checked you can read it back.
- Cron format: minute hour day month weekday (user) command.
