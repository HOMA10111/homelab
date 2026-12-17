# homelab

My home lab for practicing Windows Server, networking and Linux admin work.
Everything runs in VirtualBox on my PC. Each folder is one lab with what I set up,
the commands I used and screenshots.

I study Computer Systems and Networks at Wrocław University of Science and Technology
and finished the three Cisco CCNA courses (ITN, SRWE, ENSA). Here I practice the
things from those courses and from the IT support / sysadmin job ads I apply to.

## Labs

| Lab | Topic | Status |
|-----|-------|--------|
| 1 | [Active Directory, DNS, DHCP](lab1-ad-dns-dhcp/) | done |
| 2 | [Users, groups, GPO, file share, helpdesk tickets](lab2-users-shares-gpo/) | done |
| 3 | [Ubuntu Server: SSH keys, users, nginx, ufw, logs, cron](lab3-linux-server/) | done |
| 4 | [OPNsense firewall with a second network](lab4-opnsense-firewall/) | done |
| 5 | [Zabbix monitoring and helpdesk alerts](lab5-zabbix-monitoring/) | done |
| 6 | Veeam backup and file restore | next |
| 7 | GLPI helpdesk and asset management | planned |

## Network

All VMs are in a VirtualBox NAT network called LabNet (10.10.10.0/24, gateway 10.10.10.1).
I turned off the VirtualBox DHCP in it, so addresses come from my domain controller.

| Host | OS | Role | IP |
|------|----|------|----|
| DC01 | Windows Server 2025 | domain controller, DNS, DHCP | 10.10.10.10 |
| CL01 | Windows 11 Enterprise | domain client (in LAN50 behind FW01 since lab 4) | DHCP |
| SRV01 | Ubuntu Server 26.04 | Linux server (lab 3), Zabbix server (lab 5) | 10.10.10.20 |
| FW01 | OPNsense | firewall (lab 4) | 10.10.10.2 / 192.168.50.1 |
