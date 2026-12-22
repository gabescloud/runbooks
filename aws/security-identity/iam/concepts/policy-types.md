---
title: "IAM policy types"
type: guide
status: draft
summary: "Every AWS policy type: what it attaches to, whether it grants or limits, and how large it can be."
tags: [aws, iam, organizations, policies]
applies_to: ["AWS IAM", "AWS STS", "AWS Organizations"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html
  - https://docs.aws.amazon.com/organizations/latest/userguide/orgs_reference_limits.html
  - https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_rcps.html
owner: W1-06
---

# IAM policy types

## Overview

AWS has eight kinds of policy that can affect a request. They look alike because most share one JSON language, but they attach to different things, and only some of them can grant access. Choosing the wrong type is a common reason that a correct-looking policy does nothing.

## How it works

A policy's type comes from where it's attached. That decides whose requests it sees and whether an `Allow` in it means "grant this" or "don't filter this out".

| Type | Attaches to | Effect of `Allow` | Has `Principal`? |
|---|---|---|---|
| Identity-based | IAM user, group or role | Grants | No, the principal is the identity |
| Resource-based | A resource: bucket, queue, key, role (its trust policy) | Grants, including to other accounts | Yes |
| Permissions boundary | IAM user or role | Sets the maximum for identity-based grants | No |
| SCP | Organization root, OU or account | Sets the maximum for principals in member accounts | No |
| RCP | Organization root, OU or account | Doesn't grant; you write `Deny` statements | Yes, always `"*"` |
| Session policy | One STS session, passed at creation | Sets the maximum for that session | No |
| VPC endpoint policy | An interface or gateway endpoint | Sets what can pass through the endpoint | Yes |
| ACL | S3 bucket or object, and a few others | Grants, to other accounts or groups | Not IAM JSON |

How these combine is in [policy-evaluation-logic.md](policy-evaluation-logic.md).

**Identity-based policies** come as managed policies, which have their own ARN and versions and attach to many identities, and inline policies, which live and die with one identity.

**SCPs and RCPs** are mirror images. An SCP follows your principals wherever they go. An RCP guards your resources whoever calls, including principals from outside the organization. Neither affects the management account or service-linked roles. RCPs also don't apply to AWS managed KMS keys or to `kms:RetireGrant`.

**Endpoint policies** see only traffic through that endpoint. The same principal can go around them over the internet unless another policy requires the endpoint.

**ACLs** predate IAM. Leave S3 ACLs disabled and use bucket policies.

## Key decisions and trade-offs

| Question | Choose |
|---|---|
| Same permissions for several roles? | Customer managed policy: versioned, reusable, reviewable |
| Permission that must never exist without its role? | Inline policy |
| Another account needs one resource? | Resource-based policy |
| Another account needs many things? | A role in your account with a [trust policy](trust-policies.md) |
| Rule that account administrators can't undo? | SCP for your principals, RCP for your resources |
| One caller should get less than the role allows? | Session policy |

AWS managed policies are a quick start, and AWS can change them. Don't build least privilege on them.

## Common tasks

### List everything attached to a role

Four different calls, because each attachment type is separate:

```bash
role=<ROLE_NAME>
aws iam list-attached-role-policies --role-name "$role"
aws iam list-role-policies --role-name "$role"
aws iam get-role --role-name "$role" \
  --query 'Role.{Trust:AssumeRolePolicyDocument,Boundary:PermissionsBoundary}'
aws organizations list-policies-for-target \
  --target-id 111122223333 --filter SERVICE_CONTROL_POLICY
```

The last call must run in the management account or a delegated administrator account. It lists direct attachments only, so repeat it for each parent OU and the root.

### Measure a policy against its limit

IAM ignores whitespace when it counts, so compare the minified size:

```bash
jq -c . policy.json | tr -d '\n' | wc -m
```

`jq -c` keeps spaces that are inside strings, so this can overstate the size slightly, never understate it.

> [!WARNING]
> Unverified: the AWS CLI commands weren't run against a live account.

## Gotchas and limits

| Policy | Maximum size | Adjustable? |
|---|---|---|
| Managed policy | 6,144 characters each | No |
| Inline, user | 2,048 characters across all inline policies | No |
| Inline, group | 5,120 characters across all inline policies | No |
| Inline, role | 10,240 characters across all inline policies | No |
| Role trust policy | 2,048 characters | Yes, to 8,192 |
| Session policies | 2,048 characters for the JSON document plus managed policy ARNs | No |
| SCP | 10,240 characters | No |
| RCP | 5,120 characters | No |

| Attachment | Default | Maximum |
|---|---|---|
| Managed policies per role | 20 | 25 |
| Managed policies per user | 10 | 20 |
| Managed policies per group | 10 | 10 |
| Customer managed policies per account | 1,500 | 10,000 |
| SCPs per root, OU or account | 10 | |
| RCPs per root, OU or account | 5, including `RCPFullAWSAccess` | |
| Managed policy ARNs per session | 10 | |

Sources: [IAM and STS quotas](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html) and [Organizations quotas](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_reference_limits.html).

- **Older material gives smaller SCP limits.** If a tool rejects an SCP above 5,120 characters, the tool may be out of date.
- **Whitespace counts for SCPs and RCPs saved through the CLI or an SDK.** The Organizations console strips it and the API doesn't, so minify in pipelines.
- **`RCPFullAWSAccess` uses one of the five RCP slots** and can't be detached.
- **A group isn't a principal.** You can't name one in a resource-based policy.
- **Boundaries can't be attached to groups**, only to users and roles.

## Security and cost notes

A resource-based policy can open a resource to another account, or to everyone, without any change in IAM. Review those with IAM Access Analyzer as well as reviewing roles. See [access-analyzer.md](../../security-services/access-analyzer.md).

## Related

- [policy-evaluation-logic.md](policy-evaluation-logic.md)
- [policy-grammar.md](policy-grammar.md)
- [permission-boundaries.md](permission-boundaries.md)
- [Service control policies](../../../foundations/policies/scp/README.md)
- [Resource control policies](../../../foundations/policies/rcp/README.md)
