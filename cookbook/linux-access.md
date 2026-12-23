# Linux: users, SSH and sudo

Getting people in, and keeping everyone else out.

[All pages](README.md)

## Users

### Create an admin user with an SSH key

🟧 **Change** · Linux host · bash

```bash
U=jdoe   # EDIT
PUBKEY='ssh-ed25519 AAAA... jdoe@laptop'   # EDIT
sudo useradd -m -s /bin/bash "$U"
sudo usermod -aG sudo "$U"
sudo install -d -m 700 -o "$U" -g "$U" "/home/$U/.ssh"
echo "$PUBKEY" | sudo tee "/home/$U/.ssh/authorized_keys" >/dev/null
sudo chown "$U:$U" "/home/$U/.ssh/authorized_keys"
sudo chmod 600 "/home/$U/.ssh/authorized_keys"
```

> The admin group is `sudo` on Debian and Ubuntu, `wheel` on RHEL-family. Never run `usermod -G` without `-a`: it removes every other group.
> This account has no password yet, and sudo asks for one. Set it with `sudo passwd jdoe`.

### Check a user's groups, sudo rights and password state

🟩 **Read-only check** · Linux host · bash

```bash
id jdoe
sudo -l -U jdoe
sudo chage -l jdoe
```

### Lock an account

🟧 **Change** · Linux host · bash

```bash
sudo usermod --lock --expiredate 1 jdoe
```

> Locking the password alone doesn't stop SSH keys. Expiring the account does.
> It doesn't end a session that's already open. For that: `sudo loginctl terminate-user jdoe`.

### Unlock it

🟥 **Rollback** · Linux host · bash

```bash
sudo usermod --unlock --expiredate '' jdoe
```

> For an account that only uses keys, `usermod` warns that it has no password. The expiry is still cleared, so SSH works again.

### Who's logged in, and who was

🟩 **Read-only check** · Linux host · bash

```bash
w
last -n 20
```

## SSH

### Make a key and copy it to a server

🟧 **Change** · Your machine · bash

```bash
ssh-keygen -t ed25519 -C "you@example.com"
ssh-copy-id jdoe@server.example.com
```

> Set a passphrase when it asks. Without one, anyone who copies the file has your access.

### Find out why SSH refuses you

🟩 **Read-only check** · Your machine · bash

```bash
ssh -vv jdoe@server.example.com
```

> "Connection timed out" is a network or firewall problem. "Connection refused" means nothing is listening. "Permission denied (publickey)" is the wrong user, the wrong key, or bad permissions on `~/.ssh`.

### See the settings sshd really uses

🟩 **Read-only check** · Linux host · bash

```bash
sudo sshd -T | grep -Ei '^(permitrootlogin|passwordauthentication|pubkeyauthentication|port) '
```

### Allow keys only

🟧 **Change** · Linux host · bash

```bash
printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' | sudo tee /etc/ssh/sshd_config.d/10-keys-only.conf
sudo sshd -t && sudo systemctl reload ssh
sudo sshd -T | grep -Ei '^(passwordauthentication|kbdinteractiveauthentication) '
```

Expect: `no` twice.

> Keep your current session open and test a new login before you close it. The service is `sshd` on RHEL-family.
> Still `yes`? Older releases don't read `sshd_config.d`. Put both lines at the top of `/etc/ssh/sshd_config` instead.

### Allow passwords again

🟥 **Rollback** · Linux host · bash

```bash
sudo rm /etc/ssh/sshd_config.d/10-keys-only.conf
sudo sshd -t && sudo systemctl reload ssh
```

> Only for as long as you need it. A server that takes passwords from the internet gets guessed at all day.

### Tunnel to a private database through a jump host

🟧 **Change** · Your machine · bash

```bash
ssh -N -L 5432:db.internal.example.com:5432 jdoe@bastion.example.com
```

> While it runs, connect to `localhost:5432`.

## Sudo

### Edit sudo rules safely

🟧 **Change** · Linux host · bash

```bash
sudo visudo -f /etc/sudoers.d/ops
sudo visudo -c
```

Expect: `parsed OK` for every file. Never edit sudoers with a plain editor: one typo locks everyone out of sudo.

---

_Status: draft, 2026-12-22. Syntax-checked; most recipes run on Ubuntu 24.04. The dnf, disk-resizing and boot recipes were not run._
