---
title: "AWS CLI setup and profiles"
type: guide
status: draft
summary: "How AWS CLI v2 finds its credentials and Region, and how to set up SSO and role profiles."
tags: [aws, cli, sso, credentials]
applies_to: ["AWS CLI v2 (PKCE sign-in from 2.22.0)"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-configure.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-role.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html
owner: W1-06
---

# AWS CLI setup and profiles

## Overview

The AWS CLI needs three things for each call: credentials, a Region and an output format. It looks for each one in several places and uses the first it finds. Most "wrong account" and "wrong Region" mistakes come from a source that you forgot was set.

## How it works

### Two files

| | `~/.aws/config` | `~/.aws/credentials` |
|---|---|---|
| Holds | Region, output, SSO and role settings | Static access keys |
| Section name | `[profile dev]`, but `[default]` | `[dev]`, never with the word `profile` |
| Needed with SSO | Yes | No |
| Override path with | `AWS_CONFIG_FILE` | `AWS_SHARED_CREDENTIALS_FILE` |

On Windows the folder is `%UserProfile%\.aws`. If a profile has keys in both files, the credentials file wins. With SSO or roles you don't need a credentials file at all.

### Credential precedence

The first source that returns credentials is used:

1. Command line options, such as `--profile`
2. Environment variables, such as `AWS_ACCESS_KEY_ID`
3. Assume role (a profile with `role_arn`)
4. Assume role with web identity
5. IAM Identity Center
6. Credentials file
7. Custom process (`credential_process`)
8. Config file
9. Container credentials (ECS, EKS Pod Identity)
10. EC2 instance profile

Numbers 3 to 8 are read from the selected profile. In practice the question is: is a profile named on the command line, are keys in the environment, what does the profile say, and is there a role on the machine?

> [!IMPORTANT]
> `--profile` and `AWS_PROFILE` aren't equal. Access keys in the environment beat `AWS_PROFILE`, so exporting a profile name does nothing while old keys are still exported. An explicit `--profile` makes the CLI skip the environment keys. The botocore source (`credentials.py`, version 1.43.62) implements it this way.

### Region resolution

`--region`, then `AWS_REGION`, then `AWS_DEFAULT_REGION`, then `region` in the profile. If none is set, most commands stop with `You must specify a region`.

## Key decisions and trade-offs

| Sign-in method | Use it for | Credentials on disk |
|---|---|---|
| `aws configure sso` | People, in an organization with Identity Center | Short-lived, cached |
| `aws login` | People, in one account without Identity Center. Uses the console sign-in | Short-lived, cached |
| Role profile | Reaching another account from a profile you already have | Short-lived, cached |
| `credential_process` | Password managers and Roles Anywhere | Depends on the helper |
| `aws configure` with access keys | Last resort. See [identity-choices.md](../security-identity/iam/concepts/identity-choices.md) | Permanent, in plain text |

## Common tasks

### Set up SSO

```bash
aws configure sso
```

The wizard asks for a session name, start URL, SSO Region and scopes, opens a browser, then lets you choose an account and role. It writes this:

```ini
[sso-session corp]
sso_region = us-east-1
sso_start_url = https://example.awsapps.com/start
sso_registration_scopes = sso:account:access

[profile dev]
sso_session = corp
sso_account_id = 111122223333
sso_role_name = ReadOnlyAccess
region = us-east-1

[profile prod]
sso_session = corp
sso_account_id = 444455556666
sso_role_name = ReadOnlyAccess
region = us-east-1
```

Add more profiles by copying a `[profile]` block. They share one session, so a single login covers all of them:

```bash
aws sso login --sso-session corp
aws sts get-caller-identity --profile dev
aws sso logout
```

If the machine has no browser, add `--use-device-code`. The default sign-in (PKCE, from version 2.22.0) needs a browser on the same device.

Profiles that put `sso_start_url` directly in the `[profile]` block use the legacy format. It works, but the token isn't refreshed automatically. Move them to an `sso-session`.

### Assume a role from a profile

```ini
[profile prod-admin]
role_arn = arn:aws:iam::444455556666:role/<ROLE_NAME>
source_profile = dev
role_session_name = jdoe
region = us-east-1
```

`aws s3 ls --profile prod-admin` now gets credentials from `dev`, calls `AssumeRole`, and caches the result in `~/.aws/cli/cache` until it expires. Optional settings:

| Setting | Purpose |
|---|---|
| `external_id` | Third-party roles |
| `mfa_serial` | Prompts for an MFA code. Only useful when the source is an IAM user |
| `duration_seconds` | Longer or shorter session |
| `credential_source` | Use instead of `source_profile` on AWS compute: `Ec2InstanceMetadata`, `EcsContainer` or `Environment` |

### Chain roles

A `source_profile` can itself be a role profile:

```ini
[profile hub]
role_arn = arn:aws:iam::111122223333:role/hub
source_profile = dev

[profile spoke]
role_arn = arn:aws:iam::444455556666:role/spoke
source_profile = hub
```

AWS caps chained sessions at one hour. An SSO profile is already a role session, so `hub` is chained too. A `duration_seconds` above 3600 fails here. See [roles-and-sts.md](../security-identity/iam/concepts/roles-and-sts.md).

### See what is in effect

```bash
aws configure list --profile dev
aws configure list-profiles
aws sts get-caller-identity --profile dev
```

`aws configure list` shows each value and where it came from, which quickly finds a stray environment variable. Clear those with:

```bash
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
```

```powershell
Remove-Item Env:AWS_ACCESS_KEY_ID, Env:AWS_SECRET_ACCESS_KEY, Env:AWS_SESSION_TOKEN, Env:AWS_PROFILE -ErrorAction SilentlyContinue
```

### Hand credentials to a tool that can't read profiles

```bash
eval "$(aws configure export-credentials --profile dev --format env)"
```

These are now environment variables. They override `AWS_PROFILE` and stop working when they expire, so use a separate shell.

> [!WARNING]
> Unverified: the commands weren't run. They need AWS CLI v2 and an account, and neither was available. The behavior comes from the AWS CLI user guide, and the `--profile` detail from botocore's source.

## Gotchas and limits

- **The v2 pager blocks scripts.** Output goes to `less` or a similar program by default. Set `AWS_PAGER=""`, add `--no-cli-pager`, or put `cli_pager =` in the profile.
- **`[profile default]` and `[default]`**: use `[default]`.
- **A stale role cache** can keep old session tags or an old session name. Delete the files in `~/.aws/cli/cache` to force a new session.
- **Leave `[default]` without credentials** if you work in several accounts. A forgotten `--profile` then fails instead of running somewhere.

## Security and cost notes

`~/.aws` holds tokens that work until they expire. Keep it out of backups, dotfile repositories and container images.

## Related

- [cli-query-and-output.md](cli-query-and-output.md)
- [cli-cookbook.md](cli-cookbook.md)
- [cloudshell.md](cloudshell.md)
- [IAM Identity Center concepts](../security-identity/identity-center/concepts.md)
- [Assume-role failures](../security-identity/iam/troubleshooting/assume-role-failures.md)
