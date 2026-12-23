# Scenarios: Windows PCs

Help desk basics for one person's computer.

[All pages](README.md)

## No internet

### 1. Which part is broken

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-NetIPConfiguration
Test-NetConnection
Resolve-DnsName example.com
```

> No gateway: Wi-Fi, cable or DHCP. `PingSucceeded : True` but the name fails: DNS. An address starting with `169.254` means DHCP never answered.

### 2. Is a proxy in the way

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' | Select-Object ProxyEnable, ProxyServer, AutoConfigURL
netsh winhttp show proxy
```

### 3. How good is the Wi-Fi

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
netsh wlan show interfaces
```

> Below about 50% signal, expect drops. `netsh wlan show wlanreport` (as admin) writes a report of the last three days.

### 4. Forget a Wi-Fi network and join it again

🟧 **Change** · Windows PC · PowerShell

```powershell
netsh wlan delete profile name="Office WiFi"
```

> Have the password first.

### 5. Reset the network stack

🟧 **Change** · Windows PC · PowerShell (Admin)

```powershell
netsh winsock reset
netsh int ip reset
ipconfig /flushdns
```

> Restart afterwards. It clears static addresses, so write those down first.

## The PC is slow

### 1. What's using it

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name, Id, CPU, @{n='MB';e={[int]($_.WorkingSet64/1MB)}}
```

### 2. Uptime and free space

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
(Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime | Select-Object Days, Hours
Get-Volume -DriveLetter C | Select-Object DriveLetter, SizeRemaining, Size
```

> "Shut down" with Fast Startup on doesn't reset uptime. Restart does.

### 3. What starts at sign-in

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-CimInstance Win32_StartupCommand | Select-Object Name, Location, Command
```

> Turn them off in Task Manager, Startup apps.

### 4. Is the disk failing

🟩 **Read-only check** · Windows PC · PowerShell (Admin)

```powershell
Get-PhysicalDisk | Select-Object FriendlyName, MediaType, HealthStatus, OperationalStatus
Get-PhysicalDisk | Get-StorageReliabilityCounter | Select-Object DeviceId, Temperature, Wear, ReadErrorsTotal
```

> Anything but `Healthy`: back up first, troubleshoot second.

## An app crashes, or Windows does

### 1. Recent app crashes

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='Application Error'; StartTime=(Get-Date).AddDays(-7)} -MaxEvents 10 | Format-List TimeCreated, Message
```

> "Faulting module" names the file that failed. The same one every time points at that app or driver.

### 2. Blue screens and sudden power-offs

🟩 **Read-only check** · Windows PC · PowerShell (Admin)

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,1001,6008} -MaxEvents 10 | Format-List TimeCreated, ProviderName, Message
Get-ChildItem C:\Windows\Minidump -ErrorAction SilentlyContinue
```

> 1001 from `BugCheck` or `Microsoft-Windows-WER-SystemErrorReporting` carries the stop code. 41 alone means it lost power or froze.

### 3. Devices with a problem

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-PnpDevice -PresentOnly | Where-Object Status -ne 'OK' | Select-Object Status, Class, FriendlyName, InstanceId
```

### 4. Test the memory

🟧 **Change** · Windows PC · PowerShell (Admin)

```powershell
mdsched.exe
```

> It asks to restart. Save work first. The result shows up after sign-in, and in the System log.

## The printer won't print

### 1. What's stuck

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-Printer | Select-Object Name, PrinterStatus, PortName, JobCount
Get-Printer | Get-PrintJob
```

### 2. Can you reach it

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Test-NetConnection printer.example.com -Port 9100
```

> 9100 is the usual port for network printers. If it fails, the printer is off or its address changed.

### 3. Clear a stuck queue

🟧 **Change** · Windows PC · PowerShell (Admin)

```powershell
Stop-Service Spooler
Remove-Item C:\Windows\System32\spool\PRINTERS\* -Force
Start-Service Spooler
```

> This deletes every waiting job for everyone on this machine.

## A shared folder won't open

### 1. Is the server reachable

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Test-NetConnection fileserver.example.com -Port 445
net use
```

### 2. Is it using an old password

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
cmdkey /list
klist
```

### 3. Clear the saved sign-in and tickets

🟧 **Change** · Windows PC · PowerShell

```powershell
cmdkey /delete:fileserver.example.com
klist purge
```

> Use the name exactly as `cmdkey /list` shows it. New group membership only counts after signing out and in again.

### 4. Map the drive again

🟧 **Change** · Windows PC · PowerShell

```powershell
net use Z: /delete
net use Z: \\fileserver.example.com\Team /persistent:yes
```

## Remote Desktop won't connect

### 1. Is the port open

🟩 **Read-only check** · Your machine · PowerShell

```powershell
Test-NetConnection pc01.example.com -Port 3389
```

### 2. Is Remote Desktop turned on

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections
Get-Service TermService
```

Expect: `fDenyTSConnections : 0`, and the service running.

### 3. Turn it on

🟧 **Change** · Windows PC · PowerShell (Admin)

```powershell
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 0
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop'
```

> Never open 3389 to the internet. Use a VPN or a gateway.
> Leave Network Level Authentication on, so people sign in before they get a session.

### 4. Turn it off again

🟥 **Rollback** · Windows PC · PowerShell (Admin)

```powershell
Set-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections -Value 1
Disable-NetFirewallRule -DisplayGroup 'Remote Desktop'
```

### 5. Who has a session open

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
quser
```

### 6. Free a stuck session

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
logoff (Read-Host 'ID from quser')
```

> Unsaved work in that session is lost.

## Can't sign in, or keeps being asked to

### 1. How is this PC joined, and is its sign-in healthy

🟩 **Read-only check** · Windows PC · PowerShell

```powershell
dsregcmd /status
```

> Look at `AzureAdJoined`, `DomainJoined` and `AzureAdPrt`. `AzureAdPrt : NO` on a work PC explains repeated sign-in prompts.

### 2. Does it trust the domain

🟩 **Read-only check** · Windows PC · PowerShell (Admin)

```powershell
Test-ComputerSecureChannel
```

Expect: `True`.

> To repair it, or to unlock an account, see [Windows: local users and Active Directory](windows-users-ad.md).

## BitLocker asks for a recovery key

### 1. Which key does it want

🟩 **Read-only check** · Windows PC · PowerShell (Admin)

```powershell
manage-bde -status C:
manage-bde -protectors -get C:
```

> The recovery screen shows a key ID. Match it to the one stored in Entra ID, Active Directory or the person's Microsoft account. The second command shows the key itself, so don't paste its output anywhere.

### 2. Pause it before a firmware update

🟧 **Change** · Windows PC · PowerShell (Admin)

```powershell
Suspend-BitLocker -MountPoint C: -RebootCount 1
```

> Protection comes back by itself after one restart. `Resume-BitLocker -MountPoint C:` brings it back now.

---

_Status: draft, 2026-12-23. Not run on Windows. The PowerShell was checked for syntax only._
