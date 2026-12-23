# Windows: networking and firewall

The PowerShell versions of ipconfig, ping, telnet and netstat.

[All pages](README.md)

## Look

### Addresses, gateway and DNS servers

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-NetIPConfiguration
Get-DnsClientServerAddress -AddressFamily IPv4
```

### Is a port open

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Test-NetConnection -ComputerName server.example.com -Port 443
```

Expect: `TcpTestSucceeded : True`

### Trace the route

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Test-NetConnection -ComputerName example.com -TraceRoute
```

### What's listening, and which process owns it

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-NetTCPConnection -State Listen | Select-Object LocalAddress, LocalPort, @{n='Process';e={(Get-Process -Id $_.OwningProcess).Name}} | Sort-Object LocalPort
```

### Look up a name, or ask one server

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Resolve-DnsName example.com
Resolve-DnsName example.com -Type MX -Server 1.1.1.1
```

### Routing table

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-NetRoute -AddressFamily IPv4 | Sort-Object RouteMetric | Format-Table DestinationPrefix, NextHop, InterfaceAlias, RouteMetric
```

## Change

### Flush DNS and renew DHCP

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Clear-DnsClientCache
ipconfig /release
ipconfig /renew
```

> Don't release over a remote session. You'll cut yourself off. Run `ipconfig /renew` alone.

### Set a static address

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
$if = 'Ethernet'   # EDIT
New-NetIPAddress -InterfaceAlias $if -IPAddress 10.0.1.20 -PrefixLength 24 -DefaultGateway 10.0.1.1
Set-DnsClientServerAddress -InterfaceAlias $if -ServerAddresses 10.0.0.10,10.0.0.11
```

> Over a remote session, a wrong address cuts you off. Have console access first.

### Go back to DHCP

🟥 **Rollback** · Windows host · PowerShell (Admin)

```powershell
$if = 'Ethernet'   # EDIT
Remove-NetIPAddress -InterfaceAlias $if -AddressFamily IPv4 -Confirm:$false
Remove-NetRoute -InterfaceAlias $if -DestinationPrefix 0.0.0.0/0 -Confirm:$false
Set-NetIPInterface -InterfaceAlias $if -Dhcp Enabled
Set-DnsClientServerAddress -InterfaceAlias $if -ResetServerAddresses
```

> This drops the connection for a moment, so don't run it over a remote session.

### Add a permanent route

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
New-NetRoute -DestinationPrefix 10.20.0.0/16 -InterfaceAlias 'Ethernet' -NextHop 10.0.1.254
```

## Firewall

### Profiles, and rules for one port

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-NetFirewallProfile | Select-Object Name, Enabled, DefaultInboundAction
Get-NetFirewallPortFilter | Where-Object LocalPort -eq 443 | Get-NetFirewallRule | Select-Object DisplayName, Enabled, Direction, Action
```

### Open a port to one network

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
New-NetFirewallRule -DisplayName 'App HTTPS in' -Direction Inbound -Protocol TCP -LocalPort 443 -RemoteAddress 10.0.0.0/8 -Action Allow
```

### Remove that rule

🟥 **Rollback** · Windows host · PowerShell (Admin)

```powershell
Remove-NetFirewallRule -DisplayName 'App HTTPS in'
```

> Don't turn the firewall off to test. Add a rule, test, then remove it.

## Packets

### Capture without installing anything

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
pktmon start --capture --file-name C:\Temp\trace.etl
pktmon stop
pktmon etl2pcap C:\Temp\trace.etl --out C:\Temp\trace.pcapng
```

> Reproduce the problem between start and stop. `C:\Temp` must exist. Open the result in Wireshark. Needs Windows 10 2004, Server 2022 or newer.

---

_Status: draft, 2026-12-22. Not run on Windows. Cmdlets and parameters match the Windows Server 2019 catalog. The Active Directory cmdlets and classic .exe tools are not in that catalog, so they are from knowledge only._
