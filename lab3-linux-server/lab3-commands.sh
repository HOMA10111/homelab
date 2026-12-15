# Lab 3 - Ubuntu Server SRV01
# Not meant to run as one script, these are the commands in the order I used them.

# --- on Windows (host) ---
# port forwarding on the LabNet NAT network
# & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" natnetwork modify --netname LabNet --port-forward-4 "ssh-srv01:tcp:[127.0.0.1]:2222:[10.10.10.20]:22"
# & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" natnetwork modify --netname LabNet --port-forward-4 "http-srv01:tcp:[127.0.0.1]:8080:[10.10.10.20]:80"

# SSH key just for the lab
# ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\homelab_ed25519 -C "anton@homelab"
# type $env:USERPROFILE\.ssh\homelab_ed25519.pub | ssh -p 2222 anton@127.0.0.1 "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"

# ~/.ssh/config
# Host srv01
#     HostName 127.0.0.1
#     Port 2222
#     User anton
#     IdentityFile ~/.ssh/homelab_ed25519

# --- on SRV01 ---
ip a
ping -c 3 10.10.10.1
ping -c 3 google.com

# time zone and updates
sudo timedatectl set-timezone Europe/Warsaw
sudo apt update
sudo apt upgrade -y
sudo reboot
apt list --upgradable 2>/dev/null | wc -l

# SSH hardening
sudo tee /etc/ssh/sshd_config.d/01-hardening.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF
sudo sshd -t && sudo systemctl restart ssh
sudo sshd -T | grep -Ei 'passwordauthentication|kbdinteractive|permitrootlogin'
# test from Windows: ssh -o PubkeyAuthentication=no -p 2222 anton@127.0.0.1 -> Permission denied (publickey)

# users, groups, folder
sudo groupadd ksiegowosc
sudo groupadd it
sudo useradd -m -s /bin/bash -G ksiegowosc anowak
sudo useradd -m -s /bin/bash -G it jwisniewski
id anowak
id jwisniewski

sudo mkdir -p /srv/ksiegowosc
sudo chown root:ksiegowosc /srv/ksiegowosc
sudo chmod 2770 /srv/ksiegowosc
ls -ld /srv/ksiegowosc

sudo -u anowak touch /srv/ksiegowosc/faktura.txt
sudo ls -l /srv/ksiegowosc
sudo -u jwisniewski ls /srv/ksiegowosc     # Permission denied

# nginx
sudo apt install -y nginx
systemctl status nginx --no-pager
echo "<h1>SRV01 - homelab</h1>" | sudo tee /var/www/html/index.html
curl http://localhost

# ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw allow 'Nginx HTTP'
sudo ufw enable
sudo ufw status verbose
sudo ufw delete allow 'Nginx HTTP'   # test: page stops working
sudo ufw allow 'Nginx HTTP'

# logs
sudo grep "UFW BLOCK" /var/log/ufw.log | tail -3
sudo journalctl -u ssh --since today --no-pager | tail -15
sudo tail -5 /var/log/nginx/access.log

# backup + cron
sudo mkdir -p /backup
sudo chmod 700 /backup
sudo tee /usr/local/bin/backup-ksiegowosc.sh <<'EOF'
#!/bin/bash
tar -czf /backup/ksiegowosc-$(date +%F-%H%M).tar.gz -C /srv ksiegowosc
find /backup -name 'ksiegowosc-*.tar.gz' -mtime +7 -delete
EOF
sudo chmod 750 /usr/local/bin/backup-ksiegowosc.sh
sudo /usr/local/bin/backup-ksiegowosc.sh
sudo sh -c 'ls -l /backup; tar -tzf /backup/ksiegowosc-*.tar.gz'

echo "*/2 * * * * root /usr/local/bin/backup-ksiegowosc.sh" | sudo tee /etc/cron.d/backup-ksiegowosc   # test
grep CRON /var/log/syslog | tail -3
echo "0 2 * * * root /usr/local/bin/backup-ksiegowosc.sh" | sudo tee /etc/cron.d/backup-ksiegowosc     # final
