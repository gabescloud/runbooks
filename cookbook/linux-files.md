# Linux: files, text and search

Finding things, reading them, and moving them around.

[All pages](README.md)

## Find

### Find files by name

🟩 **Read-only check** · Linux host · bash

```bash
find /etc -iname '*ssh*' 2>/dev/null
```

### Find big files on one filesystem

🟩 **Read-only check** · Linux host · bash

```bash
sudo find / -xdev -type f -size +500M -exec ls -lh {} + 2>/dev/null
```

### Find files changed in the last day

🟩 **Read-only check** · Linux host · bash

```bash
sudo find /etc -type f -mtime -1
```

### Search inside files, with line numbers

🟩 **Read-only check** · Linux host · bash

```bash
sudo grep -rn --include='*.conf' 'listen' /etc
```

### See what's using the space, largest first

🟩 **Read-only check** · Linux host · bash

```bash
sudo du -xh --max-depth=1 /var 2>/dev/null | sort -rh | head
```

## Read and filter

### Follow a log live

🟩 **Read-only check** · Linux host · bash

```bash
sudo tail -F /var/log/syslog
```

> On RHEL, Rocky, Alma and Amazon Linux 2 the file is `/var/log/messages`. Amazon Linux 2023 has neither by default: use `journalctl -f`.

### Count the most common values in a column

🟩 **Read-only check** · Linux host · bash

```bash
awk '{print $1}' access.log | sort | uniq -c | sort -rn | head
```

Expect: The top client IPs, if this is a web server access log.

### Print lines between two patterns

🟩 **Read-only check** · Linux host · bash

```bash
sed -n '/BEGIN/,/END/p' file.txt
```

## Change

### Replace text in a file, keeping a backup

🟧 **Change** · Linux host · bash

```bash
sed -i.bak 's/old-value/new-value/g' app.conf
diff app.conf.bak app.conf
```

Expect: Only the lines you meant to change.

### Put the original back

🟥 **Rollback** · Linux host · bash

```bash
mv app.conf.bak app.conf
```

### Preview a sync before you run it

🟪 **Test** · Linux host · bash

```bash
rsync -avhn --delete /data/ /backup/data/
```

Expect: A list of what would be copied and deleted. Nothing changes because of `-n`.

### Sync two folders

🟧 **Change** · Linux host · bash

```bash
rsync -avh --delete /data/ /backup/data/
```

> The trailing slash on the source means "the contents of". Without it you get `/backup/data/data`. `--delete` removes files that aren't in the source.
> Check that the source is mounted first. Syncing an empty folder with `--delete` empties the backup.

### Pack and unpack a tarball

🟧 **Change** · Linux host · bash

```bash
tar -czf backup.tar.gz -C /etc nginx
tar -tzf backup.tar.gz | head
mkdir -p /tmp/restore && tar -xzf backup.tar.gz -C /tmp/restore
```

## Permissions

### Show owner, group and mode

🟩 **Read-only check** · Linux host · bash

```bash
stat -c '%A %a %U:%G %n' /etc/passwd
```

Expect: `-rw-r--r-- 644 root:root /etc/passwd`

### Fix ownership and modes on a web folder

🟧 **Change** · Linux host · bash

```bash
sudo chown -R root:www-data /var/www/site
sudo find /var/www/site -type d -exec chmod 755 {} +
sudo find /var/www/site -type f -exec chmod 644 {} +
```

> The web server can read the site and can't change it, so a hacked page can't rewrite your code. Give it write access only where the app needs it, such as an uploads folder: `sudo chown -R www-data /var/www/site/uploads`.
> `www-data` is the Debian and Ubuntu name. RHEL-family uses `nginx` or `apache`. Never use `chmod -R 777`.

---

_Status: draft, 2026-12-22. Syntax-checked; most recipes run on Ubuntu 24.04. The dnf, disk-resizing and boot recipes were not run._
