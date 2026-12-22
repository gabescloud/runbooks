# Linux: services, processes and logs

Why isn't it running, what is it doing, and what did it say before it died.

[All pages](README.md)

## Services

### Check one service

🟩 **Read-only check** · Linux host · bash

```bash
systemctl status nginx --no-pager
```

Expect: `Active: active (running)`

### List everything that failed

🟩 **Read-only check** · Linux host · bash

```bash
systemctl --failed --no-pager
```

Expect: `0 loaded units listed.`

### Restart a service, and start it at boot

🟧 **Change** · Linux host · bash

```bash
sudo systemctl restart nginx
sudo systemctl enable nginx
```

> Test the config first when the program can: `sudo nginx -t`, `sudo sshd -t`, `sudo apachectl configtest`.

### Override a setting without editing the packaged unit

🟧 **Change** · Linux host · bash

```bash
sudo systemctl edit nginx
sudo systemctl daemon-reload
sudo systemctl restart nginx
```

### Remove your overrides

🟥 **Rollback** · Linux host · bash

```bash
sudo systemctl revert nginx
sudo systemctl restart nginx
```

## Logs

### Read a service's logs from the last hour

🟩 **Read-only check** · Linux host · bash

```bash
sudo journalctl -u nginx --since '1 hour ago' --no-pager
```

### Errors only, this boot

🟩 **Read-only check** · Linux host · bash

```bash
sudo journalctl -p err -b --no-pager
```

### Logs from the boot before a crash

🟩 **Read-only check** · Linux host · bash

```bash
sudo journalctl -b -1 -e
```

> This needs persistent logs. If it says no such boot, create `/var/log/journal` and restart `systemd-journald`.

### Kernel messages, including out-of-memory kills

🟩 **Read-only check** · Linux host · bash

```bash
sudo dmesg -T | grep -iE 'oom|killed process|error' | tail
```

## Processes and load

### What's using CPU and memory

🟩 **Read-only check** · Linux host · bash

```bash
ps aux --sort=-%cpu | head
ps aux --sort=-%mem | head
```

### Quick health check

🟩 **Read-only check** · Linux host · bash

```bash
uptime
free -h
df -hT
vmstat 1 5
```

> In `free`, read the "available" column, not "free". High load with idle CPU usually means processes waiting on disk (`wa` in vmstat).

### What's listening, and which process owns it

🟩 **Read-only check** · Linux host · bash

```bash
sudo ss -tulpn
```

### Stop a process, politely first

🟧 **Change** · Linux host · bash

```bash
PID=12345   # EDIT
kill "$PID"
sleep 5
kill -0 "$PID" 2>/dev/null && kill -9 "$PID"
```

## Scheduled jobs

### See timers and cron jobs

🟩 **Read-only check** · Linux host · bash

```bash
systemctl list-timers --all --no-pager
sudo crontab -l
ls /etc/cron.d/
```

### Edit your cron jobs

🟧 **Change** · Linux host · bash

```bash
crontab -e
```

> Cron runs with almost no PATH. Use full paths and send output to a file: `0 2 * * * /opt/backup.sh >> /var/log/backup.log 2>&1`

---

_Status: draft, 2026-12-22. Syntax-checked; most recipes run on Ubuntu 24.04. The dnf, disk-resizing and boot recipes were not run._
