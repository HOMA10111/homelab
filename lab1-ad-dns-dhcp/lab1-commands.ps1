# Lab 1 — Active Directory, DNS and DHCP
# Commands used to build the lab, in order. No passwords are stored here:
# the commands that need one ask for it interactively.

# ---------------------------------------------------------------
# 0. HOST (Windows, PowerShell) — isolated NAT network for the lab
# ---------------------------------------------------------------
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" natnetwork add --netname LabNet --network "10.10.10.0/24" --enable --dhcp off
& "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" natnetwork list


# ---------------------------------------------------------------
# 1. DC01 (Windows Server 2025, PowerShell as Administrator)
# ---------------------------------------------------------------

# Network adapter name
Get-NetAdapter

# Static IP, gateway and temporary DNS (needed for online activation)
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 10.10.10.10 -PrefixLength 24 -DefaultGateway 10.10.10.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 1.1.1.1

# Connectivity checks
ipconfig
ping 10.10.10.1
ping google.com

# Activate the evaluation version and rename the server
slmgr /ato
Rename-Computer -NewName DC01 -Restart

# Time zone (Kerberos needs synchronized clocks)
Set-TimeZone -Id "Central European Standard Time"


# ---------------------------------------------------------------
# 2. Active Directory Domain Services
# ---------------------------------------------------------------
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

# New forest lab.local with integrated DNS (asks for the DSRM password, then reboots)
Install-ADDSForest -DomainName "lab.local" -DomainNetbiosName "LAB" -InstallDns


# ---------------------------------------------------------------
# 3. DNS
# ---------------------------------------------------------------
Get-DnsServerZone
Get-DnsServerForwarder
# Add-DnsServerForwarder -IPAddress 1.1.1.1   # only if no forwarder is configured

nslookup dc01.lab.local
nslookup google.com
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, PDCEmulator


# ---------------------------------------------------------------
# 4. DHCP
# ---------------------------------------------------------------
Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerInDC -DnsName dc01.lab.local -IPAddress 10.10.10.10

Add-DhcpServerv4Scope -Name "LabClients" -StartRange 10.10.10.100 -EndRange 10.10.10.200 -SubnetMask 255.255.255.0
Set-DhcpServerv4OptionValue -ScopeId 10.10.10.0 -Router 10.10.10.1 -DnsServer 10.10.10.10 -DnsDomain lab.local

Get-DhcpServerv4Scope
Get-DhcpServerv4OptionValue -ScopeId 10.10.10.0


# ---------------------------------------------------------------
# 5. CL01 (Windows 11, Terminal as Administrator)
# ---------------------------------------------------------------
ipconfig /all              # expect 10.10.10.1xx, DHCP server and DNS = 10.10.10.10
ping dc01.lab.local

# Rename and join the domain in one step (asks for LAB\Administrator password, then reboots)
Add-Computer -DomainName lab.local -NewName CL01 -Credential LAB\Administrator -Restart

# After logging in as LAB\Administrator
whoami
hostname
(Get-CimInstance Win32_ComputerSystem).Domain


# ---------------------------------------------------------------
# 6. Verification on DC01
# ---------------------------------------------------------------
Get-ADComputer CL01
Get-DhcpServerv4Lease -ScopeId 10.10.10.0
