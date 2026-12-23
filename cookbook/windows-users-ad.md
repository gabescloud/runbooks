# Windows: local users and Active Directory

The AD cmdlets need RSAT: `Add-WindowsCapability -Online -Name Rsat.ActiveDirectory.DS-LDS.Tools~~~~0.0.1.0` on Windows 10 and 11, or `Install-WindowsFeature RSAT-AD-PowerShell` on a server.

[All pages](README.md)

## Local

### Who's a local administrator

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Get-LocalGroupMember -Group 'Administrators'
```

### Create a local admin

🟧 **Change** · Domain-joined host · PowerShell (Admin)

```powershell
$pw = Read-Host -AsSecureString 'Password'
New-LocalUser -Name 'svc-ops' -Password $pw -FullName 'Ops account'
Add-LocalGroupMember -Group 'Administrators' -Member 'svc-ops'
```

> Never use the same password on two machines: one stolen password then opens both. Windows LAPS sets a different one on each.

### Remove it

🟥 **Rollback** · Domain-joined host · PowerShell (Admin)

```powershell
Remove-LocalUser -Name 'svc-ops'
```

## Find users

### One user's state

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Get-ADUser jdoe -Properties LockedOut, Enabled, PasswordLastSet, PasswordExpired, LastLogonDate | Select-Object Name, Enabled, LockedOut, PasswordExpired, PasswordLastSet, LastLogonDate
```

### A user's groups, and a group's members

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Get-ADPrincipalGroupMembership jdoe | Select-Object Name
Get-ADGroupMember 'Domain Admins' -Recursive | Select-Object Name, SamAccountName
```

### Everyone locked out

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Search-ADAccount -LockedOut -UsersOnly | Select-Object Name, SamAccountName
```

### Enabled accounts not used in 90 days

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly | Where-Object Enabled | Select-Object Name, LastLogonDate
```

> The date behind this can lag by up to two weeks. Treat the list as leads, not proof.

## Fix users

### Unlock, and reset a password

🟧 **Change** · Domain-joined host · PowerShell (Admin)

```powershell
Unlock-ADAccount -Identity jdoe
Set-ADAccountPassword -Identity jdoe -Reset -NewPassword (Read-Host -AsSecureString 'New password')
Set-ADUser -Identity jdoe -ChangePasswordAtLogon $true
```

### Find what keeps locking an account

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
$pdc = (Get-ADDomain).PDCEmulator
Get-WinEvent -ComputerName $pdc -FilterHashtable @{LogName='Security'; Id=4740} -MaxEvents 20 | Select-Object TimeCreated, @{n='User';e={$_.Properties[0].Value}}, @{n='Source';e={$_.Properties[1].Value}}
```

### Disable a leaver

🟧 **Change** · Domain-joined host · PowerShell (Admin)

```powershell
Disable-ADAccount -Identity jdoe
```

> Open sessions carry on for a while. Sign them out of the cloud too, and end any VPN or remote sessions.

### Enable them again

🟥 **Rollback** · Domain-joined host · PowerShell (Admin)

```powershell
Enable-ADAccount -Identity jdoe
```

## Domain health

### Is this computer's trust intact

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
Test-ComputerSecureChannel -Verbose
```

Expect: `True`

### Repair the trust without rejoining

🟧 **Change** · Domain-joined host · PowerShell (Admin)

```powershell
Test-ComputerSecureChannel -Repair -Credential (Get-Credential)
```

### Replication and domain controller health

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
repadmin /replsummary
dcdiag /q
netdom query fsmo
```

Expect: No replication failures, and no output from `dcdiag /q`.

## Group Policy

### Apply policy now

🟧 **Change** · Domain-joined host · PowerShell (Admin)

```powershell
gpupdate /force
```

### See which policies applied, and why not

🟩 **Read-only check** · Domain-joined host · PowerShell (Admin)

```powershell
gpresult /h C:\Temp\gp.html /f
Invoke-Item C:\Temp\gp.html
```

---

_Status: draft, 2026-12-22. Not run on Windows. Cmdlets and parameters match the Windows Server 2019 catalog. The Active Directory cmdlets and classic .exe tools are not in that catalog, so they are from knowledge only._
