# W1-08: OS fundamentals

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-08 exactly as specified in plan/wave-1/W1-08-os-fundamentals.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-08 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 11 files and 2 folder READMEs |
| Linked by | Every Linux and Windows package (W3-01 to W3-07), EC2 and Azure VM docs (W2-07, W2-12), Docker (W2-14). |

## Mission

Write the Linux and Windows fundamentals and the distro-differences reference that every OS doc builds on. `distro-differences.md` is the one place distro divergence is summarized; later Linux topics link to it and add their own per-topic tables.

## Boundaries

Everything else under `linux/` and `windows/`, including both top-level READMEs, is wave 3. Scripting standards are W1-01 and W1-02.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### linux/

#### `linux/distro-differences.md` (reference)

What actually differs between distros.

Must cover:

- package manager
- network config stack (netplan, ifupdown, NetworkManager, systemd-networkd)
- firewall frontend
- AppArmor vs SELinux
- log file names
- default cloud image usernames
- support lifecycles (verify)

### linux/fundamentals/

#### `linux/fundamentals/filesystem-hierarchy.md` (guide)

Where things live.

Must cover:

- /etc, /var, /opt, /usr/local, /run, /proc, /sys
- config vs state vs logs

#### `linux/fundamentals/permissions.md` (guide)

Permission model.

Must cover:

- octal and symbolic modes
- umask
- setuid/setgid/sticky
- ACLs
- chattr
- capabilities

#### `linux/fundamentals/processes-and-signals.md` (guide)

ps/pgrep/pkill ; TERM vs KILL vs HUP ; nice ; zombies ; /proc/PID.

#### `linux/fundamentals/shell-essentials.md` (guide)

Redirection, pipes, job control, quoting ; login vs non-login profile load order.

#### `linux/fundamentals/text-processing-cheatsheet.md` (reference)

grep, sed, awk, cut, sort, uniq, xargs, tr one-liners for log analysis.

#### `linux/fundamentals/find-archive-rsync-cheatsheet.md` (reference)

find -exec vs xargs -0 ; tar flags ; compression choices ; rsync trailing-slash semantics.

### windows/fundamentals/

#### `windows/fundamentals/versions-and-lifecycle.md` (guide)

Server 2016-2025 and client lifecycles (verify dates) ; LTSC vs Annual channel ; Standard vs Datacenter licensing.

#### `windows/fundamentals/remote-management.md` (guide)

Server Core and sconfig ; WinRM and PowerShell Remoting ; RSAT ; Windows Admin Center ; OpenSSH server.

#### `windows/fundamentals/roles-and-features.md` (guide)

Install-WindowsFeature vs DISM ; features on demand ; offline sources.

#### `windows/fundamentals/cmdlet-quick-reference.md` (reference)

Weekly-use cmdlets grouped by task.

Must cover:

- services, processes, events, networking, disks, local users, certificates, scheduled tasks, remoting

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `linux/fundamentals/README.md`
- `windows/fundamentals/README.md`

## Accuracy traps

1. Cover the releases supported when you write (verify): Ubuntu LTS, Debian stable, RHEL 9 and 10 and their rebuilds, Amazon Linux 2023 (check Amazon Linux 2's end-of-support date) and SLES. Mention end-of-life versions only as migration context.
2. Merged /usr is the norm on current distros (/bin links to /usr/bin); don't teach paths that assume otherwise.
3. Bash startup files: login shells read /etc/profile, then the first of ~/.bash_profile, ~/.bash_login and ~/.profile; interactive non-login shells read ~/.bashrc. That's the 'works over SSH, fails in cron' explanation.
4. Permissions: setgid on directories (group inheritance), the sticky bit on shared directories, the ACL mask that silently caps named-user permissions, and capabilities as the alternative to setuid.
5. Zombie processes can't be killed (their parent has to reap them), and processes in uninterruptible sleep (D state) ignore SIGKILL.
6. Windows lifecycle dates come from Microsoft's lifecycle pages (verify). Windows Server 2016 leaves extended support in January 2027; call it out.
7. WinRM listens on 5985 (HTTP) and 5986 (HTTPS); PowerShell 7 can also remote over SSH; RSAT installs as Features on Demand on Windows client.

## Validation

- Run Linux commands on at least one Debian-family and one RHEL-family system (containers are fine for fundamentals).
- Run Windows examples on a supported Windows Server in a lab.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-08`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-08: OS fundamentals` is open with the package report as its description.
