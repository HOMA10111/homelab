# Lab 2 - users, groups, file share, GPO, helpdesk tickets
# Run on DC01 in an elevated PowerShell unless noted otherwise.
# Passwords are entered with Read-Host, none are stored here.

# --- OUs ---
New-ADOrganizationalUnit -Name "Firma" -Path "DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Uzytkownicy" -Path "OU=Firma,DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Komputery" -Path "OU=Firma,DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Grupy" -Path "OU=Firma,DC=lab,DC=local"
New-ADOrganizationalUnit -Name "Disabled" -Path "OU=Firma,DC=lab,DC=local"

Get-ADComputer CL01 | Move-ADObject -TargetPath "OU=Komputery,OU=Firma,DC=lab,DC=local"

# --- groups ---
New-ADGroup -Name "GG_Ksiegowosc" -GroupScope Global -GroupCategory Security -Path "OU=Grupy,OU=Firma,DC=lab,DC=local"
New-ADGroup -Name "GG_IT" -GroupScope Global -GroupCategory Security -Path "OU=Grupy,OU=Firma,DC=lab,DC=local"

# --- users ---
$pass = Read-Host -AsSecureString "Start password"
$ou = "OU=Uzytkownicy,OU=Firma,DC=lab,DC=local"

New-ADUser -Name "Anna Nowak" -GivenName Anna -Surname Nowak -SamAccountName anowak -UserPrincipalName anowak@lab.local -Department "Ksiegowosc" -Path $ou -AccountPassword $pass -Enabled $true -ChangePasswordAtLogon $true
New-ADUser -Name "Piotr Kowalski" -GivenName Piotr -Surname Kowalski -SamAccountName pkowalski -UserPrincipalName pkowalski@lab.local -Department "Ksiegowosc" -Path $ou -AccountPassword $pass -Enabled $true -ChangePasswordAtLogon $true
New-ADUser -Name "Jan Wisniewski" -GivenName Jan -Surname Wisniewski -SamAccountName jwisniewski -UserPrincipalName jwisniewski@lab.local -Department "IT" -Path $ou -AccountPassword $pass -Enabled $true -ChangePasswordAtLogon $true
New-ADUser -Name "Marek Zielinski" -GivenName Marek -Surname Zielinski -SamAccountName mzielinski -UserPrincipalName mzielinski@lab.local -Department "IT" -Path $ou -AccountPassword $pass -Enabled $true -ChangePasswordAtLogon $true

Add-ADGroupMember -Identity GG_Ksiegowosc -Members anowak, pkowalski
Add-ADGroupMember -Identity GG_IT -Members jwisniewski, mzielinski

Get-ADUser -Filter * -SearchBase $ou | Select-Object Name, SamAccountName, Enabled
Get-ADGroupMember GG_Ksiegowosc | Select-Object Name
Get-ADGroupMember GG_IT | Select-Object Name

# --- share + NTFS ---
New-Item -Path "C:\Shares\Ksiegowosc" -ItemType Directory
New-SmbShare -Name "Ksiegowosc" -Path "C:\Shares\Ksiegowosc" -FullAccess "LAB\Domain Users"

icacls "C:\Shares\Ksiegowosc" /inheritance:r
icacls "C:\Shares\Ksiegowosc" /grant "Administrators:(OI)(CI)F"
icacls "C:\Shares\Ksiegowosc" /grant "SYSTEM:(OI)(CI)F"
icacls "C:\Shares\Ksiegowosc" /grant "LAB\GG_Ksiegowosc:(OI)(CI)M"
icacls "C:\Shares\Ksiegowosc" /grant "LAB\GG_IT:(OI)(CI)RX"
icacls "C:\Shares\Ksiegowosc"

# test on CL01 (as anowak, then as jwisniewski)
# whoami /groups | findstr GG_
# New-Item "\\dc01\Ksiegowosc\test.txt" -ItemType File

# --- GPOs (made in Group Policy Management) ---
# GPO_Dysk_K_Ksiegowosc, linked to OU Uzytkownicy:
#   User Configuration > Preferences > Windows Settings > Drive Maps
#   K:  Update  \\dc01.lab.local\Ksiegowosc  label Ksiegowosc
#   Item-level targeting: user in security group LAB\GG_Ksiegowosc
# GPO_Komputery_Logon, linked to OU Komputery:
#   Computer Configuration > Administrative Templates > System > Logon
#   Always wait for the network at computer startup and logon = Enabled

# checks on CL01
# gpupdate /force
# gpresult /r
# gpresult /h $env:USERPROFILE\gp.html
# net use
# Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='Group Policy Drive Maps'} -MaxEvents 10 | Format-List TimeCreated, Id, Message

# --- lockout policy ---
Set-ADDefaultDomainPasswordPolicy -Identity lab.local -LockoutThreshold 5 -LockoutDuration 00:15:00 -LockoutObservationWindow 00:15:00
Get-ADDefaultDomainPasswordPolicy

# --- ticket: account locked ---
Get-ADUser pkowalski -Properties LockedOut, BadLogonCount, LastBadPasswordAttempt | Select-Object Name, LockedOut, BadLogonCount, LastBadPasswordAttempt
Search-ADAccount -LockedOut | Select-Object Name, SamAccountName
Unlock-ADAccount -Identity pkowalski

# --- ticket: password reset ---
$new = Read-Host -AsSecureString "Temporary password"
Set-ADAccountPassword -Identity pkowalski -Reset -NewPassword $new
Set-ADUser pkowalski -ChangePasswordAtLogon $true

# --- ticket: employee left ---
Disable-ADAccount -Identity mzielinski
Remove-ADGroupMember -Identity GG_IT -Members mzielinski -Confirm:$false
Set-ADUser mzielinski -Description "Zwolniony 2026-12-14"
Get-ADUser mzielinski | Move-ADObject -TargetPath "OU=Disabled,OU=Firma,DC=lab,DC=local"
Get-ADUser mzielinski -Properties Description | Select-Object Name, Enabled, Description, DistinguishedName
