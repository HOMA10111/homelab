# Lab 4 – OPNsense firewall with a second network

I put an OPNsense firewall between two networks. LabNet (10.10.10.0/24) with the domain
controller and the Linux server is the "outside", and a new internal network LAN50
(192.168.50.0/24) is the office behind the firewall. I moved the Windows client CL01 there,
so it gets DHCP from the firewall, still works in the AD domain through it, and I added a
rule that blocks SSH from the office to the Linux server.
Settings and commands are in [lab4-notes.md](lab4-notes.md).

## Network

```
LabNet 10.10.10.0/24  (DC01 10.10.10.10, SRV01 10.10.10.20, VirtualBox NAT 10.10.10.1)
        |
   em0 WAN 10.10.10.2
        FW01 (OPNsense 26.7)
   em1 LAN 192.168.50.1
        |
LAN50 192.168.50.0/24 (VirtualBox internal network) -> CL01 via DHCP
```

## What I did

1. **Install and interfaces.** FW01 with two adapters: NAT network LabNet and internal
   network LAN50. After install OPNsense had LAN and WAN the wrong way round
   (em0/em1), so I reassigned them in the console and set the IPs. DHCP on LAN gives out
   192.168.50.100–200.

![FW01 console](screenshots/01-fw01-interfaces.png)

2. **Client behind the firewall.** CL01's adapter moved to LAN50. It got 192.168.50.177 with
   gateway and DHCP server 192.168.50.1. Ping to SRV01 works with TTL 63, so the packet went
   through one router (FW01). Outbound NAT is on by default, so SRV01 sees the traffic as
   coming from 10.10.10.2.

![ipconfig](screenshots/02-cl01-dhcp-from-fw01.png)
![ping](screenshots/03-ping-through-fw01.png)

3. **Setup wizard.** Hostname fw01, domain lab.local, DNS 1.1.1.1, time zone Europe/Warsaw.
   On WAN I turned off "Block private networks", because my WAN side (LabNet) is a private
   network itself.

4. **DNS for the domain.** CL01 now uses FW01 as DNS, and FW01 doesn't know lab.local. In
   Unbound I added Query Forwarding lab.local -> 10.10.10.10 and put lab.local in Private
   Domains (otherwise Unbound drops answers with private IPs).

## Troubleshooting: gpupdate failed behind the firewall

This was the biggest part of the lab.

- `nslookup dc01.lab.local` already worked through fw01, but `gpupdate` said the clock is not
  synchronized with the domain controller.
- `w32tm /stripchart` from CL01 to DC01 showed an offset of about -84900 s, almost a day.
  DC01 was running on tomorrow's date (I had seen 12/15 in its event log a day earlier and
  didn't fix it then). Kerberos allows max 5 minutes.
- DC01 took time from its own CMOS clock. I set it to sync from pool.ntp.org as the reliable
  time source of the domain (it's the PDC emulator).
- After that gpupdate failed with "could not resolve the computer name" / "LDAP Bind failed".
  Old Kerberos tickets were made with the wrong time. Rebooting DC01 and then CL01 fixed it.
- In the end `nltest /dsgetdc` finds DC01, the SRV record for `_ldap._tcp.dc._msdcs` comes
  through fw01 and gpupdate works.

![gpupdate time error](screenshots/04-gpupdate-time-error.png)
![time offset](screenshots/05-time-offset.png)
![NTP fix on DC01](screenshots/06-dc01-ntp-fix.png)
![LDAP bind error](screenshots/07-ldap-bind-error.png)
![domain works](screenshots/08-domain-works-again.png)

## Firewall rule: no SSH from the office to SRV01

Rule on the LAN interface: Block, TCP, source LAN net, destination 10.10.10.20/32, port 22,
Quick, logging on. It has to be above "Default allow LAN to any", because with Quick the
first matching rule wins (same idea as an ACL on a Cisco router).

Before the rule both 22 and 80 were open. After it port 22 fails while ping and port 80 still
work, so only SSH is blocked. SRV01 also has ufw on it, so there are two layers now.

![rule](screenshots/09-block-rule.png)
![before](screenshots/10-test-before.png)
![after](screenshots/11-test-after.png)

## Other problems

- I removed the ISO too early during the first boot and got a `mountroot>` prompt. Restarting
  the VM fixed it.
- The PC ran out of RAM with four VMs: FW01 was paused and DC01 couldn't restore its saved
  state (VERR_MAP_FAILED). I discarded the saved state, lowered the RAM of the VMs and kept
  only the ones I needed running.

## Notes for myself

- The router of a network doesn't need a gateway on its LAN side, only on WAN.
- TTL goes down by one on every router, an easy way to see how many hops there were.
- Domain time: external NTP -> PDC emulator -> other DCs -> clients. More than 5 minutes off
  and Kerberos stops working.
- If a client uses a firewall or another DNS server, forward the AD domain to the DC.
- On firewalls the order of rules matters. Put specific block rules above broad allow rules.
- Source port in a rule is almost always "any", the client picks a random one.
- Self-signed certificate warning is fine on my own lab device, not on a real site.
