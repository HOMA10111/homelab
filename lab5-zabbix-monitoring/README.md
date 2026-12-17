# Lab 5 – Zabbix monitoring and helpdesk alerts

I installed Zabbix 8.0 LTS on the Linux server from lab 3 and added the domain controller
with Zabbix agent 2. Then I broke things on purpose and handled the alerts like helpdesk
tickets: find the cause, fix it, acknowledge the problem with a comment and watch it resolve.
Commands are in [lab5-commands.sh](lab5-commands.sh).

## Setup

```
SRV01 10.10.10.20 (Ubuntu 26.04, 3 GB RAM)
  Zabbix server 8.0 + MariaDB + nginx/PHP (web UI on port 8080)
  Zabbix agent 2 (host "Zabbix server" in the UI)
        |  10050 server asks the agent (passive)
        |  10051 agent sends data to the server (active)
DC01 10.10.10.10 (Windows Server 2025)
  Zabbix agent 2, template "Windows by Zabbix agent"
```

- The web UI uses the existing nginx on port 8080, forwarded to 127.0.0.1:8081 on my PC.
- ufw on SRV01: 8080/tcp (web) and 10051/tcp (agents) added. On DC01 the MSI installer
  opened 10050/tcp in Windows Firewall.
- Default Admin password changed after the first login.

![resources](screenshots/01-srv01-resources.png)
![tables](screenshots/02-db-tables.png)
![nginx config](screenshots/03-nginx-config.png)
![server running](screenshots/04-zabbix-server-running.png)
![setup](screenshots/05-setup-welcome.png)
![dashboard](screenshots/06-dashboard.png)
![add DC01](screenshots/07-add-host-dc01.png)
![DC01 green](screenshots/08-dc01-zbx-green.png)

## Tickets

| # | Ticket | How Zabbix showed it | Cause and fix | Duration |
|---|--------|----------------------|---------------|----------|
| 101 | Company website is down | my own item `net.tcp.service[http,127.0.0.1,80]` and trigger `last()=0`, severity High | nginx stopped, started it again | 1 min |
| 102 | Service InventorySvc not running on DC01 | Windows template | the service starts on demand and stops by itself, so false positive. Added it to `{$SERVICE.NAME.NOT_MATCHES}` on the host | – |
| 103 | Server is running out of disk space | Linux template, FS [/] used > 90% | found an 11.5 GB file in /var/tmp with `du` and `ls -lhS`, removed it | 4 min |
| 104 | Server not responding | "Zabbix agent is not available (for 5m)", ZBX icon red | ping from SRV01 gave "Destination Host Unreachable", so the whole VM was down, not just the agent. Started DC01 | 7 min |
| 105 | Server is slow | High CPU utilization (over 90% for 5m) | `top` showed two `yes` processes at 100%, killed them | 4 min |

Every problem was acknowledged with a comment on what I found and did.

![website trigger](screenshots/09-website-trigger.png)
![first alerts](screenshots/10-problems-first-alerts.png)
![disk 95%](screenshots/12-disk-95.png)
![disk alert](screenshots/13-disk-alert.png)
![du](screenshots/14-du-investigation.png)
![disk resolved](screenshots/15-disk-resolved.png)
![ping](screenshots/16-ping-unreachable.png)
![agent not available](screenshots/17-agent-not-available.png)
![top](screenshots/18-top-yes.png)
![cpu graph](screenshots/19-cpu-graph.png)
![cpu alert](screenshots/20-cpu-alert.png)
![all resolved](screenshots/21-all-resolved.png)

## Things Zabbix found on its own

- DC01 had no Windows updates for 337 days (security and compliance triggers). In a lab with
  little disk space I postponed it and acknowledged it. In a company this is patch management
  through WSUS / Intune.
- No TPM on DC01, expected for a VM.
- "Host has been restarted" after I started DC01 again.

![updates alert](screenshots/11-windows-updates-alert.png)

## Problems I ran into

- I created the DB user with the placeholder text as the password. Fixed it with `ALTER USER`
  instead of dropping the user.
- The schema import failed with "Access denied" because of a mistyped password, worked on
  the second try.
- `DBPassword=` in zabbix_server.conf had a leading space, so it wasn't read correctly.
- Pasted a Windows VBoxManage command into the Linux shell.
- With 4 VMs my PC ran out of RAM, so for this lab only SRV01 and DC01 were running.

## Notes for myself

- Zabbix server collects data, stores it in the database and evaluates triggers. The agent
  only reports what is happening on its machine.
- Passive check: server -> agent on 10050. Active check: agent -> server on 10051.
- Template = set of items and triggers. Item = one metric. Trigger = rule when it is a problem.
  Discovery found the disks and services on DC01 by itself (73 -> 155 items).
- Triggers wait (5 min for CPU and agent availability) so short spikes don't cause alerts.
- `Destination Host Unreachable` from my own IP = no ARP reply, the machine is not on the
  network. A timeout usually means a firewall.
- Acknowledge = "I saw it and I'm working on it", the problem still closes only when it is fixed.
- Don't keep acknowledging the same false positive, tune the template (alert fatigue).
- Monitoring should not run on the same server it monitors: when I stopped nginx the Zabbix UI
  went down too.
- Servers and PCs get an agent, network devices and printers are usually monitored with SNMP.
