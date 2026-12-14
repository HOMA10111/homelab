# Lab 2 – Users, groups, file share, GPO and helpdesk tickets

Built on top of lab 1 (domain lab.local, DC01 + CL01). I made a small company structure in
AD, a department share with NTFS permissions, a GPO that maps a network drive, a lockout
policy, and then went through a few typical helpdesk tickets. Commands are in
[lab2-commands.ps1](lab2-commands.ps1).

## Structure

```
lab.local
 └─ Firma
     ├─ Uzytkownicy   users
     ├─ Komputery     CL01
     ├─ Grupy         GG_Ksiegowosc, GG_IT (global security groups)
     └─ Disabled      accounts of people who left
```

| User | Login | Department | Group |
|------|-------|------------|-------|
| Anna Nowak | anowak | Ksiegowosc (accounting) | GG_Ksiegowosc |
| Piotr Kowalski | pkowalski | Ksiegowosc | GG_Ksiegowosc |
| Jan Wisniewski | jwisniewski | IT | GG_IT |
| Marek Zielinski | mzielinski | IT | removed when he "left" |

## What I did

1. Created the OUs, moved CL01 to Komputery, created the groups and four users with
   "change password at next logon".

![users and groups](screenshots/01-users-and-groups.png)

2. Logged on to CL01 as Anna. Windows asked for a new password, and she is in GG_Ksiegowosc.

![whoami /groups](screenshots/02-anna-whoami-groups.png)

3. Shared C:\Shares\Ksiegowosc. Share permissions are wide (Domain Users full), the real
   access is set with NTFS: inheritance off, accounting gets Modify, IT gets Read & Execute.

![icacls and password policy](screenshots/05-icacls-and-password-policy.png)

4. Tested it from CL01. Anna can create files, Jan can read but gets Access denied on write.

![Anna writes](screenshots/03-anna-write-share.png)
![Jan denied](screenshots/04-jan-access-denied.png)

5. GPO_Dysk_K_Ksiegowosc linked to OU Uzytkownicy: Group Policy Preferences drive map
   K: -> \\dc01.lab.local\Ksiegowosc, with item-level targeting so only GG_Ksiegowosc gets it.

![drive map](screenshots/07-gpo-drive-map.png)
![targeting](screenshots/06-gpo-targeting.png)

6. Account lockout policy: 5 bad passwords, 15 minutes lockout (visible on the screenshot
   above together with the rest of the domain password policy).

## Troubleshooting: the K: drive did not show up

This took the longest, so I write it down.

- `gpresult /r` on CL01 showed the GPO was applied to Anna and she was in the right group.
- `net use K: \\dc01\Ksiegowosc` by hand worked, so the share and permissions were fine.
- In the gpresult HTML report Drive Maps had status Success but the drive was still missing.
- Event Viewer → Application, source "Group Policy Drive Maps": warning 4098 with
  0x80070043 "The network name cannot be found".
- So the path inside the GPO was wrong. I had pasted it, and it had an invisible character
  at the end. I typed it again by hand (with the FQDN), ran `gpupdate /force`, logged off
  and on, and K: appeared.

![event 4098](screenshots/08-event-4098.png)
![gpresult](screenshots/09-gpresult.png)
![K: drive](screenshots/10-drive-k.png)

Before finding the real cause I also added GPO_Komputery_Logon on OU Komputery with
"Always wait for the network at computer startup and logon". It was not the fix here,
but it is a common setting for drive maps and I left it on.

## Helpdesk tickets

| Ticket | What I did |
|--------|------------|
| "Piotr can't log in" | 5 bad passwords locked the account. Checked with `Get-ADUser -Properties LockedOut` and `Search-ADAccount -LockedOut`, then `Unlock-ADAccount`. |
| "Piotr forgot his password" | `Set-ADAccountPassword -Reset` with a temporary password and "change at next logon". |
| "Jan can't save to the accounting folder" | Expected: IT only has read. Checked with `whoami /groups` and `icacls`. |
| "Marek left the company" | Disabled the account, removed it from GG_IT, added a description and moved it to OU Disabled. Logon now says the account is disabled. |

![locked out](screenshots/11-lockedout.png)
![search and unlock](screenshots/12-search-and-unlock.png)
![offboarding](screenshots/14-offboarding.png)
![disabled logon](screenshots/13-disabled-logon.png)

## Notes for myself

- Effective access to a share = the stricter of share and NTFS permissions. Keep share
  permissions wide and control access with NTFS and groups.
- Give permissions to groups, not to single users.
- User Configuration settings apply to users, so the GPO is linked where the user objects
  are. Computer Configuration goes to the OU with the computers.
- After adding someone to a group they have to log off and on, group membership is in
  the logon token.
- Disable accounts of people who leave instead of deleting them. The SID, file permissions
  and history stay, and it can be undone.
- When copying names or paths into GUI fields, check for trailing spaces or new lines.
- Windows 11 adds its own delay after several bad passwords at the logon screen.
