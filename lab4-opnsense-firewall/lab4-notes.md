# Lab 4 – settings and commands

## VirtualBox

- FW01: FreeBSD 64-bit, 2 CPU, 3 GB RAM for the installer (1 GB is enough after), 20 GB disk
- Adapter 1: NAT network LabNet -> em0 (WAN)
- Adapter 2: Internal network LAN50 -> em1 (LAN)
- CL01 adapter 1 moved to Internal network LAN50

## OPNsense console

- Install: login `installer` / `opnsense`, Install (UFS), set root password
- Option 1 Assign interfaces: no LAGG, no VLAN, WAN `em0`, LAN `em1`
- Option 2 Set interface IP:
  - LAN: 192.168.50.1/24, no gateway, DHCP 192.168.50.100–192.168.50.200
  - WAN: 10.10.10.2/24, gateway 10.10.10.1, DNS 1.1.1.1
- Option 7 Ping host: 10.10.10.1, 10.10.10.20, google.com

## Web GUI (https://192.168.50.1 from CL01)

- Wizard: hostname fw01, domain lab.local, DNS 1.1.1.1, no DNS override, time zone Europe/Warsaw,
  WAN "Block private networks" off
- Services > Unbound DNS > Query Forwarding: lab.local -> 10.10.10.10
- Services > Unbound DNS > Advanced > Private Domains: lab.local
- Firewall > Rules > LAN, first rule:
  Block, in, IPv4, TCP, source LAN net, destination 10.10.10.20/32, port SSH (22), Quick, Log,
  description "Block SSH LAN to SRV01"
- Firewall > Log Files > Live View to see the blocked packets

## CL01 (client in LAN50)

```cmd
ipconfig /all
ping 192.168.50.1
ping 10.10.10.20
ping google.com
nslookup dc01.lab.local
nslookup -type=SRV _ldap._tcp.dc._msdcs.lab.local
nltest /dsgetdc:lab.local
gpupdate /force

rem time check against the DC
time /t
w32tm /stripchart /computer:10.10.10.10 /samples:3 /dataonly
w32tm /resync
klist purge
```

```powershell
Test-NetConnection 10.10.10.20 -Port 22   # False after the rule
Test-NetConnection 10.10.10.20 -Port 80   # True
```

## DC01 time fix

```powershell
Get-Date
w32tm /query /status
w32tm /config /manualpeerlist:"pool.ntp.org,0x8" /syncfromflags:manual /reliable:yes /update
Restart-Service w32time
w32tm /resync /rediscover
w32tm /query /status
```
