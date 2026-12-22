---
title: "AWS CloudShell"
type: guide
status: draft
summary: "What CloudShell keeps, what it can reach, how VPC environments differ, and when a local CLI is better."
tags: [aws, cloudshell, console]
applies_to: ["AWS CloudShell"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/limits.html
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/vm-specs.html
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/using-cshell-in-vpc.html
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/aws-cloudshell-vpc-permissions-1.html
  - https://docs.aws.amazon.com/cloudshell/latest/userguide/sec-auth-with-identities.html
owner: W1-06
---

# AWS CloudShell

## Overview

CloudShell is a Linux shell in the AWS console that's already signed in as you. It suits quick commands, borrowed computers and accounts where you have no CLI profile. It's temporary by design: know what survives a session before you leave anything in it.

## How it works

Opening CloudShell starts a small Amazon Linux 2023 environment (1 vCPU, 2 GiB of memory) in the selected Region. The CLI and SDKs in it get temporary credentials for your **console identity**. If you switch roles or accounts in the console, you get a different environment with that identity's permissions. There's no separate login, and nothing to configure.

### What persists

| Item | Kept? |
|---|---|
| `$HOME` | Yes, 1 GB for each Region |
| Everything outside `$HOME`, including `dnf install` packages | No, gone when the session ends |
| Running processes | No |
| `$HOME` in a VPC environment | **No** |

Storage is per Region: files saved in `us-east-1` aren't visible in `eu-west-1`. AWS deletes a Region's stored data 120 days after your last session there ends.

### Sessions end

- After 20 to 30 minutes without keyboard or pointer input. In GovCloud, after 10 minutes. A running process doesn't count as activity.
- After about 12 hours, even while you're using it.

## Key decisions and trade-offs

| Use | When |
|---|---|
| CloudShell | Short tasks, a clean known environment, no local setup, or an account you rarely use |
| CloudShell VPC environment | Reaching a private endpoint such as an RDS database or an internal load balancer |
| Local CLI | Scripts that run for longer than the idle timeout, several accounts at once, your own editor and Git setup |
| CI/CD pipeline | Anything repeated or that changes production |

### Preinstalled tools

AWS CLI, SAM CLI, CDK, EB CLI, boto3, AWS.Tools for PowerShell, Python 3, Node.js, Java, Docker, `kubectl`, `git`, `jq`, `psql`, `tmux`, `vim`, `nano`, `make` and `zip`. Shells are Bash, `pwsh` and `zsh`. Terraform isn't on the list. Run `<tool> --version` to check versions, because AWS updates them.

## Common tasks

### Keep a tool between sessions

Put it in your home directory:

```bash
mkdir -p "$HOME/.local/bin"
install -m 0755 ./mytool "$HOME/.local/bin/mytool"
grep -q '.local/bin' ~/.bashrc || echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
df -h "$HOME"
```

### Move files

**Actions**, then **Upload file** or **Download file**, handles one file at a time. For a directory, make an archive first. For large files or many files, go through S3:

```bash
aws s3 cp report.tar.gz "s3://<BUCKET_NAME>/tmp/"
```

### Survive a dropped connection

```bash
tmux new -A -s work
```

`tmux` keeps your work if the browser tab closes and you return before the environment stops. It doesn't extend the idle timeout.

### Open a shell inside a VPC

In CloudShell, choose **+**, then **Create VPC environment**, and choose a VPC, a subnet and up to five security groups. Then check:

```bash
echo "$CLOUDSHELL_PRIVATE_IPV4"
```

VPC environments behave differently:

- No persistent storage. `$HOME` is deleted when the environment times out.
- No **Upload** or **Download** in the menu. Use S3.
- No public IP address. Internet access needs a private subnet with a NAT gateway. A public subnet doesn't work. Without internet access, AWS CLI calls need VPC endpoints.
- The VPC's DHCP options, such as custom DNS servers, aren't applied.
- Two environments at most for each IAM principal.

You need EC2 permissions to create network interfaces, listed in the [AWS policy examples](https://docs.aws.amazon.com/cloudshell/latest/userguide/aws-cloudshell-vpc-permissions-1.html). Without `ec2:DeleteNetworkInterface`, interfaces tagged `ManagedByCloudShell` are left behind.

### Allow only VPC environments

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyPublicCloudShell",
      "Effect": "Deny",
      "Action": "cloudshell:CreateEnvironment",
      "Resource": "*",
      "Condition": { "Null": { "cloudshell:VpcIds": "true" } }
    }
  ]
}
```

> [!WARNING]
> Unverified: nothing here was run in CloudShell, because no console access was available. Menu names can change.

## Gotchas and limits

- **10 concurrent shells** for each account and Region, and a monthly usage quota shared by everyone in the account and Region.
- **A bad line in `.bashrc` can lock you out.** Test it with `bash -l` in a second tab before you close the first. Deleting the home directory resets it, and deletes your files.
- **Docker images fill the disk quickly.** Space is limited.
- **Not every Region has CloudShell.** Open it in a nearby Region and pass `--region`.

All limits are from the [CloudShell quotas page](https://docs.aws.amazon.com/cloudshell/latest/userguide/limits.html).

## Security and cost notes

CloudShell can move data out of an account: anyone with console access gets a shell with internet access and a download button. To restrict it, deny `cloudshell:*`, or deny `cloudshell:GetFileDownloadUrls` and `cloudshell:GetFileUploadUrls` to block only file transfer. Don't store secrets in `$HOME`, because they stay there for up to 120 days after you stop using it. CloudShell has no charge of its own; the resources and data transfer that you use do.

## Related

- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [console-productivity.md](console-productivity.md)
- [aws-tools-for-powershell.md](aws-tools-for-powershell.md)
