# macOS

The same basics on a Mac.

[All pages](README.md)

## Look

### Version, model and uptime

🟩 **Read-only check** · Mac · zsh

```bash
sw_vers
system_profiler SPHardwareDataType | grep -E 'Model|Chip|Memory'
uptime
```

### What's using CPU and memory

🟩 **Read-only check** · Mac · zsh

```bash
top -l 2 -o cpu -n 10 -stats pid,command,cpu,mem | tail -n 11
memory_pressure | tail -n 1
```

> `top` runs twice because its first CPU reading is always wrong.

### Free space, and what's using it

🟩 **Read-only check** · Mac · zsh

```bash
df -h /System/Volumes/Data
du -xhd 1 ~ 2>/dev/null | sort -rh | head
```

> Space that Finder shows and `df` doesn't is usually local Time Machine snapshots: `tmutil listlocalsnapshots /`.

### What's listening, and which process owns it

🟩 **Read-only check** · Mac · zsh

```bash
sudo lsof -nP -iTCP -sTCP:LISTEN
```

## Network

### Address, gateway and DNS servers

🟩 **Read-only check** · Mac · zsh

```bash
ipconfig getifaddr en0
route -n get default | grep -E 'gateway|interface'
scutil --dns | grep nameserver | sort -u
```

> `en0` is Wi-Fi on most laptops. `networksetup -listallhardwareports` shows the names.

### How good is the connection

🟩 **Read-only check** · Mac · zsh

```bash
networkQuality
```

> It takes about 15 seconds and uses real data.

### Is a port open

🟩 **Read-only check** · Mac · zsh

```bash
nc -zv -G 3 server.example.com 443
```

### Flush DNS

🟧 **Change** · Mac · zsh

```bash
sudo dscacheutil -flushcache
sudo killall -HUP mDNSResponder
```

### Renew the address

🟧 **Change** · Mac · zsh

```bash
sudo ipconfig set en0 DHCP
```

## Fix

### Force a frozen app to quit

🟧 **Change** · Mac · zsh

```bash
pkill -x Safari
```

> If it ignores that, `pkill -9 -x Safari`. Unsaved work is lost.

### Read recent errors for one app

🟩 **Read-only check** · Mac · zsh

```bash
log show --last 10m --predicate 'process == "Safari" AND messageType == error' --style compact
```

### Install updates

🟩 **Read-only check** · Mac · zsh

```bash
softwareupdate --list
```

> To install them all, `sudo softwareupdate --install --all --restart`. It restarts the Mac.

### Check the disk

🟩 **Read-only check** · Mac · zsh

```bash
diskutil verifyVolume /
diskutil info disk0 | grep SMART
```

### Is the disk encrypted

🟩 **Read-only check** · Mac · zsh

```bash
fdesetup status
```

Expect: `FileVault is On.`

### Why did it wake up, or not sleep

🟩 **Read-only check** · Mac · zsh

```bash
pmset -g assertions | head -n 20
```

> The bottom lists the processes keeping it awake.

---

_Status: draft, 2026-12-23. Not run._
