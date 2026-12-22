---
title: "AWS Tools for PowerShell"
type: guide
status: draft
summary: "Installing the modular AWS.Tools, signing in with SSO, and using cmdlets in the pipeline."
tags: [aws, powershell, sso]
applies_to: ["AWS Tools for PowerShell v5", "Windows PowerShell 5.1", "PowerShell 7"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/powershell/v5/userguide/ps-installing-awstools.html
  - https://docs.aws.amazon.com/powershell/v5/userguide/creds-idc.html
  - https://docs.aws.amazon.com/powershell/v5/reference/items/Install-AWSToolsModule.html
  - https://docs.aws.amazon.com/powershell/v5/reference/items/Initialize-AWSSSOConfiguration.html
owner: W1-06
---

# AWS Tools for PowerShell

## Overview

AWS Tools for PowerShell wraps every AWS API in a cmdlet that returns .NET objects, so you filter with `Where-Object` instead of parsing text. Use it when the rest of your automation is PowerShell. If you only need a few commands, the AWS CLI works in PowerShell too.

## How it works

The tools come in three packages with the same cmdlets:

| Package | Contents | Use |
|---|---|---|
| `AWS.Tools.*` | One module per service, plus `AWS.Tools.Common` | Yes. Small and quick to load |
| `AWSPowerShell.NetCore` | Every service in one module | Only for existing scripts |
| `AWSPowerShell` | Every service, Windows PowerShell only | Only for existing scripts |

Don't mix them. They define the same cmdlet names, so whichever loads first wins.

**Naming.** Cmdlets are `Verb-<Prefix><Noun>`: an approved PowerShell verb, a service prefix, and a noun from the API. `DescribeInstances` becomes `Get-EC2Instance`, `RunInstances` becomes `New-EC2Instance`, and `TerminateInstances` becomes `Remove-EC2Instance`. You don't have to guess; look the name up (below).

**Profiles.** The cmdlets read the same `~/.aws/config` and `~/.aws/credentials` files as the CLI, including `sso-session` sections. On Windows they can also read an encrypted store that only AWS's .NET tools use, so a profile saved there is invisible to the CLI.

## Key decisions and trade-offs

| Situation | Choose |
|---|---|
| Objects, pipelines, existing PowerShell automation | AWS.Tools |
| Copying commands from AWS documentation, or Linux and macOS colleagues | AWS CLI |
| Applications and longer logic | [boto3](sdk-boto3.md) or another SDK |

## Common tasks

### Install

```powershell
Install-Module -Name AWS.Tools.Installer -Scope CurrentUser
Install-AWSToolsModule AWS.Tools.EC2, AWS.Tools.S3, AWS.Tools.SecurityToken -Scope CurrentUser -CleanUp
```

`Install-AWSToolsModule` keeps all AWS.Tools modules on one version, and installs `AWS.Tools.Common`. `-CleanUp` removes older versions. Plain `Install-Module` on a single service can leave versions that don't match and won't load together.

```powershell
Update-AWSToolsModule -CleanUp
Get-AWSPowerShellVersion
```

### Sign in with SSO

```powershell
$params = @{
    ProfileName        = 'dev'
    AccountId          = '111122223333'
    RoleName           = 'ReadOnlyAccess'
    SessionName        = 'corp'
    StartUrl           = 'https://example.awsapps.com/start'
    SSORegion          = 'us-east-1'
    RegistrationScopes = 'sso:account:access'
}
Initialize-AWSSSOConfiguration @params
Invoke-AWSSSOLogin -ProfileName dev
Get-STSCallerIdentity -ProfileName dev
```

This writes the same `sso-session` format as `aws configure sso`, so set it up once with either tool. For an account without Identity Center, `Invoke-AWSLogin` signs in with console credentials.

### Set defaults for a session

```powershell
Set-AWSCredential -ProfileName dev
Set-DefaultAWSRegion -Region us-east-1
Get-AWSCredential
```

In scripts, pass `-ProfileName` and `-Region` on each call, or splat them. A script then doesn't depend on what the shell was doing before:

```powershell
$aws = @{ ProfileName = 'dev'; Region = 'us-east-1' }
Get-S3Bucket @aws
```

### Find a cmdlet

```powershell
Get-AWSCmdletName -ApiOperation DescribeInstances
Get-AWSCmdletName -AwsCliCommand 'aws ec2 describe-instances'
Get-Command -Module AWS.Tools.EC2 -Noun *Snapshot*
```

### Use the pipeline

`Get-EC2Instance` returns reservations, as the API does. Expand them first:

```powershell
(Get-EC2Instance @aws -Filter @{ Name = 'instance-state-name'; Values = 'running' }).Instances |
    Select-Object InstanceId, InstanceType, LaunchTime,
        @{ Name = 'Name'; Expression = { ($_.Tags | Where-Object Key -eq 'Name').Value } } |
    Sort-Object LaunchTime |
    Export-Csv -Path instances.csv -NoTypeInformation
```

`-Filter` runs on the server and `Where-Object` runs on your machine. Use `-Filter` first, for the same reason as [in the CLI](cli-query-and-output.md).

Preview a change before you make it:

```powershell
$ids = (Get-EC2Instance @aws -Filter @{ Name = 'tag:Env'; Values = 'dev' }).Instances.InstanceId
Stop-EC2Instance @aws -InstanceId $ids -WhatIf
```

Remove `-WhatIf` to stop them. `Start-EC2Instance` with the same IDs reverses it.

### Assume a role

```powershell
$role = @{
    RoleArn         = 'arn:aws:iam::444455556666:role/<ROLE_NAME>'
    RoleSessionName = 'jdoe'
}
$creds = (Use-STSRole @aws @role).Credentials
Get-S3Bucket -Credential $creds -Region us-east-1
```

These credentials don't refresh. For longer jobs, use a profile with `role_arn` and `source_profile`. See [cli-setup-and-profiles.md](cli-setup-and-profiles.md).

> [!WARNING]
> Unverified: the modules weren't installed and no cmdlet was run. The install and SSO commands come from the AWS guide. The other cmdlets and parameters need a check with `Get-Help <cmdlet>` against your installed version.

## Gotchas and limits

- **Destructive cmdlets ask for confirmation.** `Remove-*` cmdlets prompt, which hangs unattended scripts. Add `-Force` only after you've tested with `-WhatIf`.
- **Cmdlets return part of the response by default.** Use `-Select '*'` for the whole response, or `-Select <Property>` for another part.
- **Pagination is automatic** on most `Get-` cmdlets. Large lists can take a while and hold everything in memory.
- **v5 has breaking changes from v4.** Pin a version in automation with `-RequiredVersion`, and read the migration guide first.
- **Windows blocks scripts by default.** `Set-ExecutionPolicy RemoteSigned -Scope CurrentUser` allows them for you alone.

## Security and cost notes

Don't pass `-AccessKey` and `-SecretKey` on the command line. PSReadLine saves command history to a plain text file.

## Related

- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [cloudshell.md](cloudshell.md), which has `pwsh` and AWS.Tools installed
- [PowerShell scripting](../../scripting/powershell/README.md)
