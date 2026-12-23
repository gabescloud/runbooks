# Windows: disks, shares and permissions

Free up C:, grow a volume, and work out who can open what.

[All pages](README.md)

## Space

### Free space per volume

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter, FileSystemLabel, @{n='FreeGB';e={[math]::Round($_.SizeRemaining/1GB,1)}}, @{n='SizeGB';e={[math]::Round($_.Size/1GB,1)}}
```

### The 20 biggest files on C:

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-ChildItem C:\ -Recurse -File -Force -ErrorAction SilentlyContinue | Sort-Object Length -Descending | Select-Object -First 20 @{n='MB';e={[int]($_.Length/1MB)}}, FullName
```

### Clean up old update files

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
DISM /Online /Cleanup-Image /AnalyzeComponentStore
DISM /Online /Cleanup-Image /StartComponentCleanup
```

> Never delete anything in `C:\Windows\WinSxS` or `C:\Windows\Installer` by hand.

## Disks

### Grow a volume after resizing the disk

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
Update-HostStorageCache
$max = (Get-PartitionSupportedSize -DriveLetter C).SizeMax
Resize-Partition -DriveLetter C -Size $max
Get-Volume -DriveLetter C
```

> If `SizeMax` hasn't changed, a recovery partition is sitting between C: and the free space.

### Find a new, empty disk

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-Disk | Where-Object PartitionStyle -eq 'RAW' | Select-Object Number, FriendlyName, SerialNumber, Size
```

> `RAW` can also mean a damaged disk that still holds data. Match the size and serial number to the disk you added.

### Format it and bring it online

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
$n = 1   # EDIT: the disk number from the check above
Initialize-Disk -Number $n -PartitionStyle GPT
New-Partition -DiskNumber $n -UseMaximumSize -AssignDriveLetter | Format-Volume -FileSystem NTFS -NewFileSystemLabel 'Data'
```

> **Formatting erases the disk.** Check the number twice.

## Shares and permissions

### Shares, who has access, and who's connected

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
Get-SmbShare
Get-SmbShareAccess -Name 'Data'
Get-SmbSession | Select-Object ClientComputerName, ClientUserName, Dialect
Get-SmbOpenFile | Select-Object ClientUserName, Path
```

### NTFS permissions on a folder

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
icacls D:\Data
```

> Over the network, a user gets the more restrictive of the share and NTFS permissions.

### Save permissions, then grant Modify to a group

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
icacls D:\Data /save C:\Temp\data-acl.txt /t /c
icacls D:\Data /grant "CORP\Finance:(OI)(CI)M"
```

### Restore the saved permissions

🟥 **Rollback** · Windows host · PowerShell (Admin)

```powershell
icacls D:\ /restore C:\Temp\data-acl.txt
```

> Restore against the **parent** folder, because the saved paths are relative to it.

### Create a share

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
New-SmbShare -Name 'Data' -Path 'D:\Data' -FullAccess 'CORP\File Admins' -ChangeAccess 'CORP\Finance'
```

### Preview a file copy

🟪 **Test** · Windows host · PowerShell (Admin)

```powershell
robocopy D:\Data E:\Data /MIR /COPYALL /R:1 /W:1 /L
```

### Copy files with their permissions

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
robocopy D:\Data E:\Data /MIR /COPYALL /R:1 /W:1 /MT:16 /LOG:C:\Temp\copy.log
```

> **`/MIR` deletes files at the destination that aren't at the source.** Exit codes 0 to 7 are success. 8 and above are failures.

---

_Status: draft, 2026-12-22. Not run on Windows. Cmdlets and parameters match the Windows Server 2019 catalog. The Active Directory cmdlets and classic .exe tools are not in that catalog, so they are from knowledge only._
