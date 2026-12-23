# Windows: patching and remote admin

What's installed, what's pending, and running it on many machines.

[All pages](README.md)

## Updates

### Recent updates and the exact build

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10
$v = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
"$($v.CurrentBuild).$($v.UBR)"
```

> Trust the build number. `Get-HotFix` doesn't list everything.

### Is a reboot pending

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
```

Expect: `False` twice.

### Reset a stuck Windows Update

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Stop-Service wuauserv, bits -Force
Rename-Item C:\Windows\SoftwareDistribution SoftwareDistribution.old
Start-Service bits, wuauserv
```

> This clears the update history shown in Settings. Delete the `.old` folder once updates work.

### Reboot on a schedule

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
shutdown /r /t 600 /c "Patching: reboot in 10 minutes"
```

### Cancel that reboot

🟥 **Rollback** · Windows host · PowerShell (Admin)

```powershell
shutdown /a
```

## Remote

### Can I reach it with PowerShell remoting

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Test-WSMan -ComputerName server01
```

### Turn remoting on

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Enable-PSRemoting -Force
```

> It's already on for Windows Server. It listens on 5985, and Windows encrypts the traffic inside a domain. 5986 (HTTPS) needs a certificate first. Never open either one to the internet.

### Open a session on one machine

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Enter-PSSession -ComputerName server01 -Credential (Get-Credential)
```

### Run a command on many machines

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
$servers = 'server01','server02'   # EDIT
Invoke-Command -ComputerName $servers -ScriptBlock { Get-Service Spooler } | Select-Object PSComputerName, Name, Status
```

### Install or remove a server feature

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Get-WindowsFeature | Where-Object Installed
Install-WindowsFeature -Name Web-Server -IncludeManagementTools
```

### Remove it

🟥 **Rollback** · Windows host · PowerShell (Admin)

```powershell
Uninstall-WindowsFeature -Name Web-Server
```

---

_Status: draft, 2026-12-22. Not run on Windows. Cmdlets and parameters match the Windows Server 2019 catalog. The Active Directory cmdlets and classic .exe tools are not in that catalog, so they are from knowledge only._
