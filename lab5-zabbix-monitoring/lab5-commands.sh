# Lab 5 - Zabbix 8.0 on SRV01 (Ubuntu 26.04), agent on DC01
# Commands in the order I used them. Passwords are not stored here.

# --- check resources ---
df -h /
free -h

# --- Zabbix repository and packages (MariaDB + nginx) ---
wget https://repo.zabbix.com/zabbix/8.0/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest+ubuntu26.04_all.deb
sudo dpkg -i zabbix-release_latest+ubuntu26.04_all.deb
sudo apt update
sudo apt install -y zabbix-server-mysql zabbix-frontend-php zabbix-nginx-conf zabbix-sql-scripts zabbix-agent2 mariadb-server

# --- database ---
sudo mysql
#   create database zabbix character set utf8mb4 collate utf8mb4_bin;
#   create user zabbix@localhost identified by '<password>';
#   grant all privileges on zabbix.* to zabbix@localhost;
#   set global log_bin_trust_function_creators = 1;
#   quit;
# change a wrong password:  alter user zabbix@localhost identified by '<password>';

zcat /usr/share/zabbix/sql-scripts/mysql/server.sql.gz | mysql --default-character-set=utf8mb4 -uzabbix -p zabbix
sudo mysql -e "set global log_bin_trust_function_creators = 0;"
sudo mysql zabbix -e "show tables;" | wc -l     # ~230

# --- server config: DBPassword=<password> in /etc/zabbix/zabbix_server.conf (no leading space) ---
sudo nano /etc/zabbix/zabbix_server.conf
sudo grep -c "^DBPassword=" /etc/zabbix/zabbix_server.conf   # must be 1

# --- web UI on nginx port 8080 ---
sudo sed -i 's/^#\s*listen\s*8080;/        listen 8080;/; s/^#\s*server_name\s*example.com;/        server_name _;/' /etc/zabbix/nginx.conf
sudo nginx -t

# --- start everything ---
sudo systemctl restart zabbix-server zabbix-agent2 nginx php8.5-fpm
sudo systemctl enable zabbix-server zabbix-agent2 nginx php8.5-fpm
systemctl status zabbix-server --no-pager | head -5
sudo tail -20 /var/log/zabbix/zabbix_server.log

# --- firewall ---
sudo ufw allow 8080/tcp comment 'Zabbix web'
sudo ufw allow 10051/tcp comment 'Zabbix server'

# --- on Windows host: port forward for the web UI ---
# & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" natnetwork modify --netname LabNet --port-forward-4 "zabbix-srv01:tcp:[127.0.0.1]:8081:[10.10.10.20]:8080"

# --- DC01 (PowerShell) after installing Zabbix agent 2 MSI ---
#   Hostname DC01, Server 10.10.10.20, ServerActive 10.10.10.20
# Get-Service "Zabbix Agent 2"
# Test-NetConnection 10.10.10.20 -Port 10051
# Get-NetFirewallRule | Where-Object DisplayName -like "*Zabbix*" | Select-Object DisplayName, Enabled

# --- web UI ---
# Host DC01: template "Windows by Zabbix agent", group "Windows servers", agent interface 10.10.10.10:10050
# Item on "Zabbix server": net.tcp.service[http,127.0.0.1,80], every 30s
# Trigger: last(/Zabbix server/net.tcp.service[http,127.0.0.1,80])=0, severity High
# DC01 macro {$SERVICE.NAME.NOT_MATCHES}: default value + |^InventorySvc$

# --- ticket 101: website down ---
sudo systemctl stop nginx
sudo systemctl start nginx

# --- ticket 103: disk full ---
sudo fallocate -l 11500M /var/tmp/bigfile
df -h /
sudo du -h --max-depth=1 / 2>/dev/null | sort -h | tail -5
sudo du -h --max-depth=1 /var 2>/dev/null | sort -h | tail -5
sudo ls -lhS /var/tmp | head -5
sudo rm /var/tmp/bigfile

# --- ticket 104: host down (DC01 powered off) ---
ping -c 3 10.10.10.10
nc -zv -w 3 10.10.10.10 10050

# --- ticket 105: high CPU ---
for i in 1 2; do (yes > /dev/null &); done
uptime
top -bn1 | head -15
sudo pkill yes
