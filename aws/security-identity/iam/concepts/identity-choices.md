---
title: "Choosing an AWS identity type"
type: guide
status: draft
summary: "Which identity to use for people, AWS workloads, CI/CD and external servers, and when an IAM user is acceptable."
tags: [aws, iam, identity-center, workload-identity]
applies_to: ["AWS IAM", "IAM Identity Center", "IAM Roles Anywhere"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_credentials_sts-comparison.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-configure.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html
owner: W1-06
---

# Choosing an AWS identity type

## Overview

The choice comes down to one question: is there already something that can prove who the caller is? A corporate login, an EC2 instance, a Kubernetes service account, a CI job token and an X.509 certificate all can. AWS exchanges that proof for temporary credentials. An IAM user is what remains when nothing can, and it brings a long-lived secret that you have to store, rotate and one day revoke.

## How it works

Every option except the IAM user ends the same way: STS returns a role session that expires. They differ in the proof.

| Identity | Proof | Credentials |
|---|---|---|
| IAM Identity Center user | Login at your identity provider | Temporary, one role per permission set and account |
| Role on AWS compute | AWS vouches for the instance, task, pod or function | Temporary, refreshed automatically |
| Role through OIDC | A signed token from the CI system or cluster | Temporary |
| Role through Roles Anywhere | A client certificate from a CA that you registered | Temporary |
| IAM user | Password or access key | **Permanent until rotated** |
| Root user | Email address, password and MFA | Permanent |

SDKs and the CLI find role credentials through their default chain, so the same code runs on a laptop, in Lambda and in a container with no keys in it. See [sdk-boto3.md](../../../tooling/sdk-boto3.md).

## Key decisions and trade-offs

### People

Use IAM Identity Center connected to your identity provider. One disable in the directory then removes access to every account, and MFA is enforced in one place.

For a single account without Identity Center, `aws login` gives the CLI temporary credentials from a console sign-in, so even an IAM user doesn't need an access key on a laptop.

### Workloads

| Where it runs | Use | Notes |
|---|---|---|
| EC2 | Role in an instance profile | Require IMDSv2 |
| ECS | Task role | The task *execution* role is a different role, used to pull images and write logs |
| Lambda | Execution role | One role per function |
| EKS | EKS Pod Identity or IRSA | Pod Identity needs an agent and no OIDC provider per cluster; IRSA works through the cluster's OIDC issuer |
| GitHub Actions, GitLab CI | OIDC role | Scope the `sub` claim. See [trust-policies.md](trust-policies.md) |
| On-premises server with a PKI | IAM Roles Anywhere | Security now rests on certificate issuance and revocation |
| On-premises server managed by Systems Manager | SSM hybrid activation role | For servers you already manage there |
| Another cloud | OIDC role, trusting that cloud's token issuer | See [identity-crosswalk.md](../../../../multi-cloud/identity-crosswalk.md) |

### When an IAM user is acceptable

Treat each one as an exception with an owner and a review date:

- **Break-glass access**, for when Identity Center or the identity provider is down. Hardware MFA, no access keys, and an alarm on use.
- **Software that supports only static keys** and can't run a credential helper.
- **Service features tied to IAM users**, such as SES SMTP credentials and service-specific credentials.

For each exception: one user per workload, minimum permissions, an `aws:SourceIp` or `aws:SourceVpce` condition where the caller's network is stable, and a rotation date.

## Common tasks

### Find IAM users that hold keys

```bash
aws iam generate-credential-report
aws iam get-credential-report --query Content --output text |
  base64 --decode |
  cut -d, -f1,4,9,11,14,16
```

The columns are the user, whether a password is enabled, and the active state and last-used date for each of the two access keys. The report is CSV. Check the header line first, because the position of a column can change. To list only old keys, see [find-old-access-keys.sh](../scripts/find-old-access-keys.sh).

### Check which identity a workload is using

Run this from inside the workload:

```bash
aws sts get-caller-identity --query Arn --output text
```

An ARN with `assumed-role/<ROLE_NAME>/` is a role. An ARN with `user/` means that a static key is being used, probably from an environment variable that comes before the role in the credential chain.

> [!WARNING]
> Unverified: these commands weren't run against a live account.

## Gotchas and limits

- **A leftover key hides the role.** Environment variables and the credentials file are read before container and instance roles. After you move a workload to a role, remove the old keys and check again.
- **On EC2, every process on the instance can use the instance role.** If two applications need different permissions, separate them.
- **Containers on EC2 can reach the instance role too**, unless you block their access to the metadata service.
- **Root isn't a break-glass user.** Keep it for the few tasks that only root can do.

## Security and cost notes

Leaked long-term access keys are a common way into AWS accounts, and no expiry limits the damage. Block new ones with an SCP and allow only the documented exceptions. IAM, STS and Identity Center have no charge. A private CA for Roles Anywhere can have one.

## Related

- [roles-and-sts.md](roles-and-sts.md)
- [trust-policies.md](trust-policies.md)
- [IAM Identity Center concepts](../../identity-center/concepts.md)
- [Rotate IAM access keys](../runbooks/rotate-iam-access-keys.md)
- [CLI setup and profiles](../../../tooling/cli-setup-and-profiles.md)
