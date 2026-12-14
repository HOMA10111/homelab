# Lab 1 – Active Directory, DNS and DHCP

Windows Server 2025 as a domain controller (AD DS, DNS, DHCP) and a Windows 11 client
joined to the domain. I did most of it in PowerShell, all commands are in
[lab1-commands.ps1](lab1-commands.ps1).

## Setup

- DC01 – Windows Server 2025, static IP 10.10.10.10
- CL01 – Windows 11 Enterprise, gets its IP from DC01
- Domain: lab.local (NetBIOS name LAB)
- VirtualBox NAT network LabNet, 10.10.10.0/24, gateway 10.10.10.1, VirtualBox DHCP turned off

## What I did

1. Installed the server, set a static IP, the time zone, activated it and renamed it to DC01.
2. Installed AD DS and created a new forest lab.local with DNS.

![DC01 in lab.local](screenshots/01-dc01-server-manager.png)

3. Checked DNS. The lab.local and _msdcs.lab.local zones were created, and names outside
   the domain go through a forwarder (1.1.1.1).

![DNS zones](screenshots/02a-dns-zones.png)
![nslookup](screenshots/02b-dns-nslookup.png)

4. Installed DHCP, authorized it in AD and made a scope 10.10.10.100–200 with the gateway,
   DNS server and domain name options.

![DHCP scope](screenshots/03-dhcp-scope-options.png)

5. Installed Windows 11 on CL01, checked that it got its address and DNS from DC01,
   then renamed it and joined it to the domain with `Add-Computer`.

![ipconfig on CL01](screenshots/05-cl01-ipconfig.png)

## Checks

- `ipconfig /all` on CL01: 10.10.10.100, DHCP server and DNS server = 10.10.10.10
- `ping dc01.lab.local` from CL01 works
- `whoami` on CL01: lab\administrator
- CL01 shows up in Active Directory Users and Computers

![whoami](screenshots/06-cl01-whoami.png)
![CL01 in ADUC](screenshots/04-aduc-computers.png)

## Problems I ran into

- The host disk filled up during the server install (VERR_DISK_FULL). VirtualBox paused
  the VM, I cleared some space and resumed it.
- At first I picked "NAT" instead of "NAT Network" for the adapter. With plain NAT the VMs
  can't see each other.
- On the client I missed the "press any key to boot from CD" prompt, so it tried to boot
  from the empty disk.
- A few typos in PowerShell parameters. Tab completion helps.

## Notes for myself

- Domain clients have to use the DC as their DNS server, otherwise they can't find the domain.
- Set the time zone before promoting the DC. Kerberos fails if clocks differ by more than 5 minutes.
- A Windows DHCP server in a domain has to be authorized in AD before it hands out addresses.
