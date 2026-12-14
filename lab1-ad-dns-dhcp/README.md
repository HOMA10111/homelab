# Lab 1 — Active Directory, DNS and DHCP on Windows Server 2025

## Goal

Build a small corporate network from scratch: a domain controller that provides
AD DS, DNS and DHCP, and a Windows 11 client that gets its address automatically
and joins the domain.

## Environment

| VM   | OS                     | Role              | IP                    |
|------|------------------------|-------------------|-----------------------|
| DC01 | Windows Server 2025    | AD DS, DNS, DHCP  | 10.10.10.10 (static)  |
| CL01 | Windows 11 Enterprise  | Domain client     | 10.10.10.100 (DHCP)   |

- Hypervisor: VirtualBox 7.2
- Network: NAT Network `LabNet`, 10.10.10.0/24, gateway 10.10.10.1,
  **built-in DHCP disabled** so the domain controller is the only DHCP server
- Domain: `lab.local` (NetBIOS name `LAB`)

All commands are in [`lab1-commands.ps1`](lab1-commands.ps1).

## Steps

### 1. Isolated lab network
Created the NAT network with `VBoxManage natnetwork add` and turned its DHCP off.
Two DHCP servers in one network would hand out conflicting settings, and a client
with the wrong DNS server cannot find the domain controller.

### 2. Windows Server base configuration
Installed Windows Server 2025 Standard (Desktop Experience) and configured it with PowerShell:
static IP 10.10.10.10/24, gateway 10.10.10.1, time zone, online activation
and hostname `DC01`.

Before creating the domain I set the correct time zone: Kerberos authentication
fails when client and server clocks differ by more than 5 minutes.

### 3. Active Directory Domain Services
Installed the AD DS role and promoted the server to the first domain controller
of a new forest, `lab.local`, with an integrated DNS server.

![Server Manager — DC01 in domain lab.local](screenshots/01-dc01-server-manager.png)

### 4. DNS
Verified the AD-integrated zones `lab.local` and `_msdcs.lab.local`
(clients use `_msdcs` to locate domain controllers) and a forwarder for
external names.

![DNS zones](screenshots/02a-dns-zones.png)

`nslookup dc01.lab.local` returns 10.10.10.10 from the local zone;
`google.com` is resolved through the forwarder (non-authoritative answer).

![nslookup](screenshots/02b-dns-nslookup.png)

### 5. DHCP
Installed the DHCP role, **authorized it in Active Directory** (unauthorized
Windows DHCP servers do not start in a domain) and created scope `LabClients`:

- range 10.10.10.100–10.10.10.200 (addresses below .100 are reserved for servers)
- option 003 Router = 10.10.10.1
- option 006 DNS Servers = 10.10.10.10
- option 015 DNS Domain Name = lab.local
- lease time 8 days (default)

![DHCP scope and options](screenshots/03-dhcp-scope-options.png)

### 6. Windows 11 client
Installed Windows 11 Enterprise, confirmed it received its whole configuration
from DC01 through DHCP (DORA), then renamed it to `CL01` and joined it to the
domain with a single `Add-Computer` command.

![ipconfig on CL01](screenshots/05-cl01-ipconfig.png)

## Verification

| Check | Result |
|-------|--------|
| CL01 address from DHCP | 10.10.10.100, DHCP server 10.10.10.10 |
| CL01 DNS server | 10.10.10.10 (domain controller) |
| Name resolution | `ping dc01.lab.local` → 10.10.10.10 |
| Domain logon | `whoami` → `lab\administrator` |
| Computer account in AD | CL01 in `lab.local/Computers` |

![whoami on CL01](screenshots/06-cl01-whoami.png)

![CL01 in Active Directory Users and Computers](screenshots/04-aduc-computers.png)

## Problems I solved

- **Host disk full during installation** (`VERR_DISK_FULL`) — VirtualBox paused
  the VM; I freed space on the host disk and resumed the installation without
  starting over.
- **VM did not boot from the ISO** (“No bootable option”) — reattached the ISO
  and pressed a key at the *Press any key to boot from CD* prompt.
- **Wrong network type** — plain *NAT* isolates every VM; switched the adapters
  to *NAT Network* `LabNet` so the machines can see each other.
- **PowerShell parameter errors** (duplicated or misspelled parameters) — read
  the error message, corrected the command and used Tab completion.

## What I learned

- Why servers need static IPs while clients use DHCP
- Why domain clients must use the domain controller as their DNS server
  (the most common reason a computer cannot join a domain)
- DHCP DORA process, lease time and DHCP authorization in AD
- DNS forwarders and authoritative vs non-authoritative answers
- Time synchronization requirements of Kerberos
