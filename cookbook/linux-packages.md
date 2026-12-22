# Linux: packages and patching

Debian and Ubuntu use apt. RHEL, Rocky, Alma and Amazon Linux 2023 use dnf.

[All pages](README.md)

## Debian and Ubuntu

### See what needs updating

🟩 **Read-only check** · Linux host · bash

```bash
sudo apt update
apt list --upgradable
```

### Patch the machine

🟧 **Change** · Linux host · bash

```bash
sudo apt upgrade -y
[ -f /var/run/reboot-required ] && cat /var/run/reboot-required
```

Expect: `*** System restart required ***` if you need a reboot, otherwise nothing.

### Which package owns a file, and which version is installed

🟩 **Read-only check** · Linux host · bash

```bash
dpkg -S /usr/bin/ssh
apt-cache policy openssh-client
```

### Hold a package at its current version

🟧 **Change** · Linux host · bash

```bash
sudo apt-mark hold nginx
apt-mark showhold
```

### Release it

🟥 **Rollback** · Linux host · bash

```bash
sudo apt-mark unhold nginx
```

### Repair an interrupted install

🟧 **Change** · Linux host · bash

```bash
sudo dpkg --configure -a
sudo apt --fix-broken install
```

## RHEL family and Amazon Linux 2023

### See what needs updating

🟩 **Read-only check** · Linux host · bash

```bash
sudo dnf check-update
```

> Exit code 100 means updates are available. It isn't an error.

### Patch the machine

🟧 **Change** · Linux host · bash

```bash
sudo dnf upgrade -y
sudo dnf needs-restarting -r
```

> The second command says whether a reboot is needed. It comes from `dnf-utils` (`yum-utils` on some releases).

### Security updates only

🟧 **Change** · Linux host · bash

```bash
sudo dnf upgrade --security -y
```

### Which package owns a file

🟩 **Read-only check** · Linux host · bash

```bash
rpm -qf /usr/bin/ssh
dnf provides '*/dig'
```

### See past transactions

🟩 **Read-only check** · Linux host · bash

```bash
sudo dnf history
```

### Undo the last transaction

🟥 **Rollback** · Linux host · bash

```bash
sudo dnf history undo last
```

---

_Status: draft, 2026-12-22. Syntax-checked; most recipes run on Ubuntu 24.04. The dnf, disk-resizing and boot recipes were not run._
