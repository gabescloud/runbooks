# IT cookbook

Find the task, copy the command. One page per topic, no theory.

**On a work machine with no internet, or want colored cards and Copy buttons?** Download [cookbook.html](cookbook.html). It is one file and works offline.

## Scenarios

| Page | What is in it |
|---|---|
| [Scenarios: servers and websites](scenarios-servers.md) | Site down, server slow, SSH, database, services, permissions, clock, what changed |
| [Scenarios: Windows PCs](scenarios-windows-pcs.md) | No internet, slow PC, crashes, printer, shares, Remote Desktop, sign-in, BitLocker |

## Linux

| Page | What is in it |
|---|---|
| [Linux: files, text and search](linux-files.md) | Find, Read and filter, Change, Permissions |
| [Linux: services, processes and logs](linux-services.md) | Services, Logs, Processes and load, Scheduled jobs |
| [Linux: disks and storage](linux-storage.md) | Disk full, Grow a disk after resizing it in the cloud, Add a disk |
| [Linux: users, SSH and sudo](linux-access.md) | Users, SSH, Sudo |
| [Linux: packages and patching](linux-packages.md) | Debian and Ubuntu, RHEL family and Amazon Linux 2023 |

## Network and TLS

| Page | What is in it |
|---|---|
| [Network troubleshooting](network-troubleshooting.md) | Address and route, DNS, Port, HTTP, Packets |
| [TLS and certificates](tls-certificates.md) | Check a live site, Check files, Create, Convert |

## Windows

| Page | What is in it |
|---|---|
| [Windows: services, processes and event logs](windows-system.md) | System, Services, Event logs, Scheduled tasks, Repair |
| [Windows: networking and firewall](windows-networking.md) | Look, Change, Firewall, Packets |
| [Windows: disks, shares and permissions](windows-storage.md) | Space, Disks, Shares and permissions |
| [Windows: local users and Active Directory](windows-users-ad.md) | Local, Find users, Fix users, Domain health, Group Policy |
| [Windows: patching and remote admin](windows-patching.md) | Updates, Remote |

## macOS

| Page | What is in it |
|---|---|
| [macOS](macos.md) | Look, Network, Fix |

## AWS

| Page | What is in it |
|---|---|
| [AWS: CLI basics](aws-cli.md) | Who am I, Get useful output, Errors |
| [AWS: EC2](aws-ec2.md) | Look, Get in, Change |
| [AWS: S3](aws-s3.md) | Look, Move data, Protect, Recover |
| [AWS: IAM](aws-iam.md) | Look, Test before you attach, AccessDenied, Change |
| [AWS: VPC and load balancers](aws-vpc.md) | Look, Change, Can A reach B, Load balancers |
| [AWS: logs, databases and cost](aws-operations.md) | Logs, RDS, Lambda, Cost |

## Azure

| Page | What is in it |
|---|---|
| [Azure: CLI basics, access and storage](azure-basics.md) | Who am I, Find things, Access, Storage |
| [Azure: VMs and networking](azure-vms-networking.md) | VMs, Networking |

## GCP

| Page | What is in it |
|---|---|
| [GCP: CLI basics, access and storage](gcp-basics.md) | Start here, Access, Storage, Logs and cost |
| [GCP: VMs, networking and containers](gcp-compute-networking.md) | Look at VMs, Get in, Change VMs, Networking, Containers and databases |

## Tools

| Page | What is in it |
|---|---|
| [Docker](docker.md) | Look, Run, Build, Compose, Clean up |
| [Kubernetes](kubernetes.md) | Where am I, What's broken, Get in, Change |
| [Git](git.md) | Daily, Undo, Rescue |
| [Terraform](terraform.md) | The loop, State, Trouble |

## Databases

| Page | What is in it |
|---|---|
| [MySQL and PostgreSQL](databases-mysql-postgres.md) | PostgreSQL, MySQL |
| [SQL Server](databases-sql-server.md) | Look, Back up and restore, Users |

## How to read a card

| Color | Meaning |
|---|---|
| 🟩 Read-only check | Changes nothing. Safe any time |
| 🟧 Change | Changes something. Read it before you paste it |
| 🟪 Test | A preview or trial run |
| 🟥 Rollback | Undoes the change above it |
| ⬜ Setup | Sets up your shell or connection |

- **Check where you are first.** Run the first card on the AWS, Azure, GCP and Kubernetes pages before any change. On a server, run `hostname`.
- **Swap in your own names.** `my-bucket`, `jdoe`, `i-0123456789abcdef0` and `10.0.1.20` are examples. Lines marked `# EDIT` need your value.
- **Each page ends with how it was checked.** Every page is a draft until someone has run it on a real system.

To change a page, edit its Markdown and run `python3 build-html.py` in this folder.
