# Scenarios: servers and websites

Common complaints about servers, with the checks in the order to run them.

[All pages](README.md)

## The website is down

Work from the outside in: name, port, certificate, web server, app.

### 1. Does the name point where you expect

🟩 **Read-only check** · Your machine · bash

```bash
dig www.example.com +short
```

> No answer: the record is gone or the domain has lapsed. Check that with `whois example.com`.

### 2. What does it answer

🟩 **Read-only check** · Your machine · bash

```bash
curl -sSIL --max-time 10 https://www.example.com
```

Expect: `200` at the end.

> Timeout: a firewall or a dead host. Refused: nothing is listening. 502 or 504: the web server is up and the app behind it isn't. 403: permissions, or a web application firewall.

### 3. Has the certificate expired

🟩 **Read-only check** · Your machine · bash

```bash
echo | openssl s_client -connect www.example.com:443 -servername www.example.com 2>/dev/null | openssl x509 -noout -subject -enddate
```

> More in [TLS and certificates](tls-certificates.md).

### 4. Is the web server running, and is its config valid

🟩 **Read-only check** · Linux host · bash

```bash
systemctl status nginx --no-pager
sudo nginx -t
sudo ss -ltnp '( sport = :80 or sport = :443 )'
```

> Apache: `sudo apachectl configtest`. The service is `apache2` on Debian and Ubuntu, `httpd` on RHEL-family.

### 5. What do the errors say

🟩 **Read-only check** · Linux host · bash

```bash
sudo tail -n 50 /var/log/nginx/error.log
```

> `connect() failed (111` means the app behind it isn't listening. `(13: Permission denied)` on a RHEL-family server is often SELinux.

### 6. Skip the web server and ask the app

🟩 **Read-only check** · Linux host · bash

```bash
curl -sS -o /dev/null -w '%{http_code} %{time_total}s\n' http://localhost:8080/
```

> If this works and the site doesn't, the problem is in the web server or load balancer. If this fails, restart the app and read its log.

## The server is slow

Find which of CPU, memory or disk is the bottleneck before restarting anything.

### 1. Is it overloaded

🟩 **Read-only check** · Linux host · bash

```bash
uptime
nproc
```

> Three load averages: 1, 5 and 15 minutes. Load well above the number from `nproc` means work is queueing.

### 2. CPU, memory or disk

🟩 **Read-only check** · Linux host · bash

```bash
vmstat 1 5
```

> Ignore the first row. High `us`: CPU work. High `wa`: waiting on disk. `si` and `so` above zero: out of memory and swapping. High `st`: the cloud host is giving you less CPU than you want.

### 3. Who's using it

🟩 **Read-only check** · Linux host · bash

```bash
ps -eo pid,user,%cpu,%mem,etime,cmd --sort=-%cpu | head
ps -eo pid,user,%cpu,%mem,etime,cmd --sort=-%mem | head
```

### 4. Did it kill something to free memory

🟩 **Read-only check** · Linux host · bash

```bash
sudo journalctl -k --since '1 day ago' | grep -iE 'out of memory|oom-kill'
```

> No output is good news.

## I can't SSH in

The error text tells you which layer failed.

### 1. Read the error

🟩 **Read-only check** · Your machine · bash

```bash
ssh -v -o ConnectTimeout=10 jdoe@server.example.com exit 2>&1 | tail -n 15
```

> Timed out: firewall, security group or a dead host. Refused: sshd isn't running, or it's another port. `Permission denied (publickey)`: you reached it, and it's the user name or the key.

### 2. Is it the wrong user name or key

🟩 **Read-only check** · Your machine · bash

```bash
ssh -G server.example.com | grep -E '^(user|hostname|port|identityfile) '
ssh-add -l
```

> Cloud images have their own user: `ubuntu` on Ubuntu, `ec2-user` on Amazon Linux and RHEL, `admin` on Debian.

### 3. Fix "unprotected private key file"

🟧 **Change** · Your machine · bash

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_ed25519
```

### 4. Fix "remote host identification has changed"

🟧 **Change** · Your machine · bash

```bash
ssh-keygen -R server.example.com
```

> Only after you know why it changed, such as a rebuilt server. If nobody rebuilt it, stop: someone could be in the middle.

### 5. Get in another way

🟩 **Read-only check** · Your machine · bash

```bash
aws ssm start-session --target i-0123456789abcdef0
```

> Azure: [run a command inside the VM](azure-vms-networking.md).
> GCP: [read the boot log or use IAP](gcp-compute-networking.md).

## The app can't reach the database

Run these from the app server, not from your laptop.

### 1. Does the name resolve, and is the port open

🟩 **Read-only check** · Linux host · bash

```bash
getent hosts db.internal.example.com
nc -zvw3 db.internal.example.com 5432
```

> Ports: PostgreSQL 5432, MySQL 3306, SQL Server 1433. Timed out: network rules. Refused: the database is down, or it only listens on its own machine.

### 2. Is the database listening beyond itself

🟩 **Read-only check** · Database host · bash

```bash
sudo ss -ltnp | grep -E ':(5432|3306|1433) '
```

> A loopback address in the output means local connections only. PostgreSQL: `listen_addresses`. MySQL: `bind-address`.

### 3. Has it run out of connections

🟩 **Read-only check** · PostgreSQL · psql

```sql
SELECT count(*) AS used, current_setting('max_connections') AS allowed FROM pg_stat_activity;
```

> MySQL: `SHOW STATUS LIKE 'Threads_connected';` and `SHOW VARIABLES LIKE 'max_connections';`.

## A service won't start

### 1. Read why

🟩 **Read-only check** · Linux host · bash

```bash
systemctl status my-app --no-pager -l
sudo journalctl -u my-app -n 50 --no-pager
```

> `status=203/EXEC`: the program's path is wrong or not executable. `status=217/USER`: the user in the unit doesn't exist.

### 2. Fix "address already in use"

🟩 **Read-only check** · Linux host · bash

```bash
sudo ss -ltnp 'sport = :8080'
```

> The last column names the process. Stop that one, or change the port.

### 3. Is it restarting in a loop

🟩 **Read-only check** · Linux host · bash

```bash
systemctl show my-app -p NRestarts -p Result -p ExecMainStatus
```

> systemd gives up after a few quick failures. After fixing the cause, run `sudo systemctl reset-failed my-app` and start it.

## Permission denied, but the file looks fine

### 1. Check every folder on the way

🟩 **Read-only check** · Linux host · bash

```bash
namei -l /var/www/site/index.html
```

> The user needs `x` on every folder in the path. One private folder blocks everything under it.

### 2. Test as that user

🟪 **Test** · Linux host · bash

```bash
sudo -u www-data cat /var/www/site/index.html > /dev/null && echo readable
```

### 3. Is SELinux blocking it

🟩 **Read-only check** · Linux host (RHEL family) · bash

```bash
getenforce
sudo ausearch -m avc -ts recent
```

> For files that moved in from somewhere else, `sudo restorecon -Rv /var/www/site` usually fixes the labels. Don't turn SELinux off.

## Sign-ins or certificates fail because the clock is wrong

### 1. Check the time on Linux

🟩 **Read-only check** · Linux host · bash

```bash
timedatectl
chronyc tracking
```

Expect: `System clock synchronized: yes`.

> `chronyc` only exists where chrony is the time service. Kerberos stops working at 5 minutes off by default.

### 2. Check the time on Windows

🟩 **Read-only check** · Windows host · PowerShell (Admin)

```powershell
w32tm /query /status
w32tm /query /source
```

> `Local CMOS Clock` as the source means it isn't syncing with anything.

### 3. Sync now

🟧 **Change** · Windows host · PowerShell (Admin)

```powershell
w32tm /resync /rediscover
```

> Linux with chrony: `sudo chronyc makestep`.

## It worked yesterday

### 1. What was installed or updated

🟩 **Read-only check** · Linux host (Debian, Ubuntu) · bash

```bash
grep -E ' (install|upgrade|remove) ' /var/log/dpkg.log | tail -n 20
```

> RHEL family: `rpm -qa --last | head -n 20`.

### 2. Which settings changed

🟩 **Read-only check** · Linux host · bash

```bash
sudo find /etc -type f -mtime -2 -ls
```

### 3. Did it reboot

🟩 **Read-only check** · Linux host · bash

```bash
last -x reboot shutdown | head
```

> A `reboot` line with no `shutdown` before it means a crash or lost power. Read the end of the previous boot with `sudo journalctl -b -1 -n 50`.

---

_Status: draft, 2026-12-23. The basic Linux checks were run on Ubuntu 24.04. The nginx, systemd, SELinux, database, clock and Windows ones were not._
