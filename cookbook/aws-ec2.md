# AWS: EC2

Find it, get into it, fix it.

[All pages](README.md)

## Look

### Find an instance by name

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-instances --filters 'Name=tag:Name,Values=*web*' --query 'Reservations[].Instances[].[InstanceId,Tags[?Key==`Name`]|[0].Value,State.Name,PrivateIpAddress,PublicIpAddress]' --output table
```

### Find what owns an IP address

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-network-interfaces --filters Name=addresses.private-ip-address,Values=10.0.1.20 --query 'NetworkInterfaces[].[NetworkInterfaceId,Description,Attachment.InstanceId]' --output table
```

### Health checks

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-instance-status --instance-ids i-0123456789abcdef0 --query 'InstanceStatuses[].[SystemStatus.Status,InstanceStatus.Status]' --output text
```

Expect: `ok ok`. If the first one fails, it's AWS's hardware: stop and start to move hosts. If the second one fails, it's your operating system.

### Boot log and screen of a machine you can't reach

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 get-console-output --instance-id i-0123456789abcdef0 --latest --output text
aws ec2 get-console-screenshot --instance-id i-0123456789abcdef0 --query ImageData --output text | base64 -d > screen.jpg
```

## Get in

### Open a shell with no SSH and no open ports

🟧 **Change** · AWS account · bash

```bash
aws ssm start-session --target i-0123456789abcdef0
```

> This needs the SSM agent, a role with `AmazonSSMManagedInstanceCore`, and the Session Manager plugin on your machine.

### Tunnel to RDP or a database through an instance

🟧 **Change** · AWS account · bash

```bash
aws ssm start-session --target i-0123456789abcdef0 --document-name AWS-StartPortForwardingSessionToRemoteHost --parameters '{"host":["db.internal.example.com"],"portNumber":["5432"],"localPortNumber":["5432"]}'
```

### Get the first Windows password

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 get-password-data --instance-id i-0123456789abcdef0 --priv-launch-key ~/.ssh/key.pem --query PasswordData --output text
```

### Why isn't it showing up in Systems Manager

🟩 **Read-only check** · AWS account · bash

```bash
aws ssm describe-instance-information --query 'InstanceInformationList[].[InstanceId,PingStatus,PlatformName,AgentVersion]' --output table
```

> Missing means one of three things: no instance role, no route to the SSM endpoints, or the agent isn't running.

## Change

### Stop, start or reboot

🟧 **Change** · AWS account · bash

```bash
aws ec2 stop-instances --instance-ids i-0123456789abcdef0
aws ec2 wait instance-stopped --instance-ids i-0123456789abcdef0
aws ec2 start-instances --instance-ids i-0123456789abcdef0
```

> Stopping releases the public IP unless it's an Elastic IP, and wipes instance store disks.

### Resize an instance

🟧 **Change** · AWS account · bash

```bash
ID=i-0123456789abcdef0   # EDIT
aws ec2 stop-instances --instance-ids "$ID"
aws ec2 wait instance-stopped --instance-ids "$ID"
aws ec2 modify-instance-attribute --instance-id "$ID" --instance-type Value=m7i.large
aws ec2 start-instances --instance-ids "$ID"
```

> Stay on the same CPU architecture. Moving from x86 to Graviton needs a new AMI.

### Snapshot a volume, then grow it

🟧 **Change** · AWS account · bash

```bash
VOL=vol-0123456789abcdef0   # EDIT
aws ec2 create-snapshot --volume-id "$VOL" --description 'before resize'
aws ec2 modify-volume --volume-id "$VOL" --size 200
aws ec2 describe-volumes-modifications --volume-ids "$VOL" --query 'VolumesModifications[].[ModificationState,Progress]' --output text
```

> Wait for `optimizing`, then grow the filesystem: [Linux](linux-storage.md) or [Windows](windows-storage.md). Volumes can't shrink.

### Make an image

🟧 **Change** · AWS account · bash

```bash
aws ec2 create-image --instance-id i-0123456789abcdef0 --name "web-$(date +%F-%H%M)" --no-reboot
```

> `--no-reboot` avoids downtime, but the filesystem may not be consistent.

### Require IMDSv2

🟧 **Change** · AWS account · bash

```bash
aws ec2 modify-instance-metadata-options --instance-id i-0123456789abcdef0 --http-tokens required --http-endpoint enabled
```

### Allow IMDSv1 again

🟥 **Rollback** · AWS account · bash

```bash
aws ec2 modify-instance-metadata-options --instance-id i-0123456789abcdef0 --http-tokens optional
```

> Only while you fix the app that needs it. With IMDSv1, one bug in a web app can hand the instance's credentials to a stranger.

### Run a command on many instances

🟧 **Change** · AWS account · bash

```bash
CMD=$(aws ssm send-command --document-name AWS-RunShellScript --targets Key=tag:Environment,Values=dev --parameters 'commands=["uptime"]' --query Command.CommandId --output text)
aws ssm list-command-invocations --command-id "$CMD" --details --query 'CommandInvocations[].[InstanceId,Status,CommandPlugins[0].Output]' --output text
```

> For Windows, use `AWS-RunPowerShellScript`.

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
