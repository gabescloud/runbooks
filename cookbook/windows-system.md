# Windows: services, processes and event logs

The first place to look when a Windows box misbehaves.

[All pages](README.md)

## System

### Version, last boot and uptime

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, LastBootUpTime
(Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
```

### Top processes by CPU time and memory

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-Process | Sort-Object CPU -Descending | Select-Object -First 10 Name, Id, CPU
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name, Id, @{n='MB';e={[int]($_.WorkingSet64/1MB)}}
```

### Installed programs, without triggering repairs

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object DisplayName | Select-Object DisplayName, DisplayVersion, Publisher | Sort-Object DisplayName
```

> Don't use `Win32_Product`. Querying it makes Windows check and repair every MSI on the machine.

## Services

### Automatic services that aren't running

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" | Select-Object Name, State, ExitCode
```

> Some of these stop on purpose when idle. Look for the one you care about.

### Restart a service

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Restart-Service -Name Spooler -Force
Get-Service -Name Spooler
```

Expect: `Running`

### Change how a service starts

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Set-Service -Name Spooler -StartupType Automatic
```

### Kill a service stuck in "Stopping"

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
$svc = Get-CimInstance Win32_Service -Filter "Name='Spooler'"
$svc.ProcessId
Stop-Process -Id $svc.ProcessId -Force
```

> Several services can share one `svchost.exe`. Check first with `tasklist /svc /fi "PID eq <id>"`.

## Event logs

### Errors from the last 24 hours

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-WinEvent -FilterHashtable @{LogName='System','Application'; Level=1,2; StartTime=(Get-Date).AddDays(-1)} -ErrorAction SilentlyContinue | Select-Object TimeCreated, ProviderName, Id, Message -First 50
```

### Who or what rebooted it

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,1074,6006,6008} -MaxEvents 20 | Select-Object TimeCreated, Id, Message | Format-List
```

> 1074 is a planned restart and names the user or process. 41 and 6008 mean it went down without a clean shutdown.

### Failed logons in the last hour

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=(Get-Date).AddHours(-1)} -ErrorAction SilentlyContinue | Select-Object TimeCreated, @{n='User';e={$_.Properties[5].Value}}, @{n='From';e={$_.Properties[19].Value}}
```

## Scheduled tasks

### Tasks and their last result

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-ScheduledTask | Where-Object State -ne 'Disabled' | Get-ScheduledTaskInfo | Select-Object TaskName, LastRunTime, LastTaskResult, NextRunTime
```

Expect: `0` in `LastTaskResult` is success.

## Repair

### Repair system files

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
DISM /Online /Cleanup-Image /RestoreHealth
sfc /scannow
```

> Run them in this order. SFC repairs from the component store, and DISM repairs the store.

---

_Status: draft, 2026-12-22. Not run on Windows. Cmdlets and parameters match the Windows Server 2019 catalog. The Active Directory cmdlets and classic .exe tools are not in that catalog, so they are from knowledge only._
