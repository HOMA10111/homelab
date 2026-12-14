# Homelab — IT Support & Network Administration

A personal VirtualBox lab where I practise the everyday work of an IT support
and network administrator: Windows Server and Active Directory, DNS, DHCP,
Group Policy, Linux servers and firewalls. Every lab is built from scratch,
documented step by step and verified with screenshots.

**Author:** Anton Homan — Computer Systems and Networks student,
Wrocław University of Science and Technology · Cisco CCNA (ITN, SRWE, ENSA) courses completed

## Labs

| # | Lab | Status |
|---|-----|--------|
| 0 | VirtualBox setup, isolated NAT network `LabNet` | ✅ Done |
| 1 | [Active Directory, DNS and DHCP on Windows Server 2025](lab1-ad-dns-dhcp/) | ✅ Done |
| 2 | Users, groups, OUs, Group Policy, file shares and NTFS permissions | ⏳ Planned |
| 3 | Ubuntu Server: SSH keys, users, ufw firewall, systemd, logs | ⏳ Planned |
| 4 | OPNsense firewall: second network, DHCP, DNS forwarding, firewall rules | ⏳ Planned |

## Network

```mermaid
flowchart TB
    NET["Internet<br/>(VirtualBox NAT gateway 10.10.10.1)"]
    NET --- LAB["LabNet · 10.10.10.0/24"]
    LAB --- DC01["DC01 · Windows Server 2025<br/>AD DS · DNS · DHCP<br/>10.10.10.10"]
    LAB --- CL01["CL01 · Windows 11 Enterprise<br/>domain client<br/>DHCP 10.10.10.100–200"]
    LAB --- SRV01["SRV01 · Ubuntu Server<br/>10.10.10.20 (lab 3)"]
    LAB --- FW01["FW01 · OPNsense<br/>WAN 10.10.10.2 (lab 4)"]
    FW01 --- LAN2["LabLAN · 192.168.50.0/24"]
```

| Host  | OS                       | Role                       | IP address                |
|-------|--------------------------|----------------------------|---------------------------|
| DC01  | Windows Server 2025      | Domain controller, DNS, DHCP | 10.10.10.10 (static)    |
| CL01  | Windows 11 Enterprise    | Domain-joined client       | DHCP (10.10.10.100–200)   |
| SRV01 | Ubuntu Server 26.04 LTS  | Linux server (lab 3)       | 10.10.10.20 (static)      |
| FW01  | OPNsense                 | Router / firewall (lab 4)  | WAN 10.10.10.2, LAN 192.168.50.1 |

## Tools

VirtualBox 7.2 · Windows Server 2025 · Windows 11 Enterprise · PowerShell ·
Ubuntu Server · OPNsense
