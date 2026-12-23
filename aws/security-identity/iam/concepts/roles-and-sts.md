---
title: "IAM roles and STS sessions"
type: guide
status: draft
summary: "How roles become temporary credentials, how long they last, and how to tag, trace and revoke sessions."
tags: [aws, iam, sts, roles]
applies_to: ["AWS IAM", "AWS STS"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_GetCallerIdentity.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_credentials_sts-comparison.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use_revoke-sessions.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html
owner: W1-06
---

# IAM roles and STS sessions

## Overview

A role is an identity with permissions and no credentials of its own. AWS Security Token Service (STS) checks the role's trust policy and hands out temporary credentials for a session. Almost all access to AWS should work this way, because temporary credentials expire without anyone rotating them.

## How it works

A role has two halves. The [trust policy](trust-policies.md) says who may become the role. The permissions policies say what the role can do. STS evaluates the first and returns an access key ID, a secret key and a session token. All three are needed to sign requests.

The caller of later requests is the **session**, not the role:

```text
Role:    arn:aws:iam::111122223333:role/deploy
Session: arn:aws:sts::111122223333:assumed-role/deploy/jdoe
```

The caller chooses the last part, the session name, and it appears in CloudTrail. Permissions aren't copied into the session. AWS evaluates the role's current policies on each request, so a policy edit affects sessions that already exist.

### Ways to get a session

| API | Caller proves identity with | Typical use | Duration |
|---|---|---|---|
| `AssumeRole` | AWS credentials | Cross-account access, elevation | 15 min to the role's maximum, default 1 h |
| `AssumeRoleWithWebIdentity` | An OIDC token | CI/CD, EKS service accounts, mobile apps | Same |
| `AssumeRoleWithSAML` | A SAML assertion | Workforce federation without Identity Center | Same |
| `GetSessionToken` | IAM user credentials, optionally MFA | MFA for CLI use by an IAM user | 15 min to 36 h, default 12 h |

The web identity and SAML calls need no AWS credentials, which is what makes keyless CI possible. Services such as EC2 and Lambda assume roles for you and refresh the credentials.

### Duration and role chaining

Each role has a maximum session duration from 1 to 12 hours, 1 hour by default. The caller can ask for less with `DurationSeconds`. Asking for more than the maximum fails.

**Role chaining** means using one role's session to assume another role. A chained session lasts at most one hour, whatever the role's maximum says. Asking for more fails; it isn't trimmed. Identity Center users start from a role session, so every role they assume afterwards is chained.

### Session tags and source identity

- **Session tags** are key-value pairs passed when assuming a role. Policies read them as `aws:PrincipalTag/<key>`. The trust policy must allow `sts:TagSession`. Mark a tag as transitive to carry it through a chain. See [abac.md](abac.md).
- **Source identity** records the original person or workload. Once set, it can't be changed and it persists through chained sessions, so CloudTrail shows who started the chain. The trust policy must allow `sts:SetSourceIdentity`.

The session name can also identify people, but each role in a chain can set a new one. Use source identity when you need attribution you can rely on.

## Key decisions and trade-offs

| Decision | Shorter or stricter | Longer or looser |
|---|---|---|
| Maximum session duration | 1 h: a stolen session dies quickly | Up to 12 h: long jobs don't need refresh logic |
| One role or a chain | Assume the target directly: full duration, simple logs | Chain through a hub: central control, 1 h cap |
| Reduce permissions per session | Session policy: one role serves many callers | Separate roles: easier to audit |

For jobs over an hour behind a chain, use an SDK that refreshes credentials. See [sdk-boto3.md](../../../tooling/sdk-boto3.md).

## Common tasks

### Find out who you are

```bash
aws sts get-caller-identity
```

`sts:GetCallerIdentity` needs no permission and works even under an explicit deny. It proves that credentials are valid and shows whose they are. It says nothing about what they can do.

### Assume a role

```bash
aws sts assume-role \
  --role-arn arn:aws:iam::444455556666:role/<ROLE_NAME> \
  --role-session-name jdoe \
  --duration-seconds 3600
```

For daily use, let a CLI profile do this. See [cli-setup-and-profiles.md](../../../tooling/cli-setup-and-profiles.md).

### Read and change the maximum duration

```bash
aws iam get-role --role-name <ROLE_NAME> --query Role.MaxSessionDuration
aws iam update-role --role-name <ROLE_NAME> --max-session-duration 14400
```

To undo it, run `update-role` again with the value that the first command printed.

### Revoke sessions that already exist

Temporary credentials can't be deleted. Instead, deny everything to sessions issued before a moment in time:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "RevokeOlderSessions",
      "Effect": "Deny",
      "Action": "*",
      "Resource": "*",
      "Condition": {
        "DateLessThan": { "aws:TokenIssueTime": "2026-12-22T09:00:00Z" }
      }
    }
  ]
}
```

Add it to the role as an inline policy. **Revoke active sessions** in the IAM console does the same with a policy named `AWSRevokeOlderSessions`, and needs `iam:PutRolePolicy`. New sessions work normally, so fix the trust policy or the leak first, or the attacker just assumes the role again.

> [!WARNING]
> Unverified: these commands and the revocation policy weren't run against a live account.

## Gotchas and limits

- **Revoking a role doesn't revoke what was chained from it.** The deny is attached to that role only. Sessions already opened in other roles continue, so revoke each one.
- **`aws:TokenIssueTime` is absent for long-term access keys.** Revocation doesn't affect them; deactivate the key.
- **Workloads break too.** Revocation hits every session of the role. Instances and tasks recover when they next get new credentials.
- **Permission set roles can't be edited in IAM.** Revoke those sessions in Identity Center.
- **Service-linked role sessions can't be revoked.**
- **Session limits:** 50 session tags, one inline session policy and 10 managed policy ARNs, with 2,048 characters for the policies together ([source](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html)).
- **STS request rate:** 600 requests per second per account and Region, shared by `AssumeRole`, `GetCallerIdentity` and others. The calling account pays for cross-account calls ([source](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html)). Cache credentials until they near expiry.

## Security and cost notes

Anyone holding the three credential values is the session until it expires. Treat the output of `assume-role` as a secret and keep it out of logs. STS calls have no charge.

## Related

- [trust-policies.md](trust-policies.md)
- [identity-choices.md](identity-choices.md)
- [abac.md](abac.md)
- [Assume-role failures](../troubleshooting/assume-role-failures.md)
- [Respond to an exposed access key](../runbooks/respond-to-exposed-access-key.md)
