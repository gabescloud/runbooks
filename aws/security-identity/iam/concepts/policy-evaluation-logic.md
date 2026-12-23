---
title: "IAM policy evaluation logic"
type: guide
status: draft
summary: "How AWS combines every policy that applies to a request into one allow or deny, with worked examples."
tags: [aws, iam, policies, security]
applies_to: ["AWS IAM", "AWS Organizations"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic_policy-eval-denyallow.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_principal.html
  - https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_rcps.html
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html
owner: W1-06
---

# IAM policy evaluation logic

## Overview

Every AWS request is evaluated against all the policies that apply to it, and the result is one allow or one deny. Knowing the order tells you which policy to change when access fails, and which one to add when access is too wide. For what each policy type is and where it attaches, see [policy-types.md](policy-types.md).

## How it works

Three rules decide most cases:

1. **The default is deny.** A request nobody allowed is implicitly denied. The account's root user is the exception: it starts with full access.
2. **An explicit deny wins.** One matching `Deny` in any applicable policy ends the evaluation, whatever the other policies allow.
3. **Policies either grant or limit.** Identity-based and resource-based policies grant. SCPs, RCPs, permissions boundaries and session policies only limit what those grants can do.

### The layers

| Layer | Applies to | Can grant? | If it's present but has no matching allow |
|---|---|---|---|
| Any policy with `Deny` | The request | No | Not applicable: a match is a final deny |
| RCP | Resources in member accounts | No | Deny |
| SCP | Principals in member accounts | No | Deny |
| Resource-based policy | The resource it's attached to | Yes | Continue to the identity-based policy (same account) |
| Identity-based policy | The user or role | Yes | Implicit deny, unless a resource-based policy granted access |
| Permissions boundary | The user or role that has one | No | Deny, with the exceptions below |
| Session policy | The session it was passed to | No | Deny, with the exceptions below |

SCPs and RCPs don't affect the organization's management account, and neither restricts service-linked roles. `RCPFullAWSAccess` is attached everywhere and can't be detached, so an RCP only ever takes effect through its `Deny` statements.

### Same account: one grant is enough

For most services, an allow in either the identity-based policy or the resource-based policy is enough when principal and resource share an account. Two resource policies are stricter, because they must allow the principal themselves:

- **Role trust policies.** An administrator with `sts:AssumeRole` on `*` still can't assume a role whose trust policy doesn't cover them.
- **KMS key policies.** An IAM policy has no effect on a key until the key policy allows the principal, or allows the account so that IAM policies can decide.

"Allows the principal" can mean naming it, or naming its account. Naming the account (`arn:aws:iam::111122223333:root`) only delegates: the principal then also needs an identity-based allow. Naming the user or role directly needs nothing more in the same account.

### Cross-account: both sides must allow

When the principal is in account A and the resource is in account B, each account decides separately and both must say yes:

- Account A: the principal's identity-based policy allows the action, inside its SCPs, boundary and session policy.
- Account B: the resource-based policy allows the principal, inside the RCPs that apply to B.

If the resource type has no resource-based policy, there is nothing for B to allow with. Assume a role in B instead, which turns the call into a same-account request.

### Resource-based grants and implicit denies

In the same account, whether a boundary or session policy limits a resource-based grant depends on exactly which ARN the grant names. This covers implicit denies only. An explicit deny always wins, and SCPs and RCPs still apply.

| The resource-based policy allows | Limited by the identity policy's implicit deny? | By the boundary's? | By the session policy's? |
|---|---|---|---|
| IAM user ARN, called by that user | No | No | Not applicable |
| Role ARN | No | **Yes** | **Yes** |
| Role session ARN (`assumed-role/name/session`) | No | No | No |
| Federated user session ARN (`federated-user/name`) | No | No | No |
| IAM user ARN, called through that user's federated session | No | **Yes** | **Yes** |
| `Principal: "*"` with a condition on `aws:PrincipalArn` | No | No | No |

The mechanism: a grant to a role ARN is a grant to the role, and the session inherits it through the role's limits. A grant to a session ARN goes straight to the principal making the request, so nothing in between can trim it. The last row matters in practice. Swapping a role ARN in `Principal` for a wildcard plus a condition looks equivalent and removes the boundary from the decision.

## Key decisions and trade-offs

| You want to | Use | Why |
|---|---|---|
| Give a principal access | Identity-based policy | It travels with the principal and is easy to audit |
| Share a resource with another account | Resource-based policy plus identity policy on the other side | Cross-account needs both |
| Stop something everywhere, whoever asks | SCP `Deny` | Local administrators can't remove it |
| Stop outsiders reaching your resources | RCP `Deny` | SCPs don't apply to principals outside your organization |
| Let a team create roles without escalating | [Permissions boundary](permission-boundaries.md) | It caps roles that don't exist yet |

Use a `Deny` for invariants and leave the rest to missing allows. A broad `Deny` can't be overridden by a later exception, only edited.

## Common tasks

### Worked examples

Account A is `111122223333`, account B is `444455556666`. No SCP or RCP blocks anything unless the row says so.

| # | Request | Policies | Result | Why |
|---|---|---|---|---|
| 1 | Role in A reads a bucket in A | Identity allows, no bucket policy | Allow | One grant is enough |
| 2 | Role in A reads a bucket in A | No identity allow, bucket policy allows the role ARN | Allow | Same account, resource-based grant |
| 3 | As 2, and the role has a boundary without S3 | | **Deny** | A role ARN grant is limited by the boundary |
| 4 | As 3, but the bucket policy names the session ARN | | Allow | A session grant isn't limited by the boundary |
| 5 | Role in A reads a bucket in B | Bucket policy allows the role ARN, no identity allow | **Deny** | A's side is missing |
| 6 | As 5, and the identity policy allows it | | Allow | Both sides allow |
| 7 | Role in A reads a bucket in A | Identity allows `s3:*`, bucket policy denies requests without TLS, request uses HTTP | **Deny** | Explicit deny wins |
| 8 | Role in A calls EC2 in `eu-west-1` | `AdministratorAccess`, SCP denies that Region | **Deny** | Explicit deny in the SCP |
| 9 | Same as 8, in the management account | | Allow | SCPs don't apply there |
| 10 | Admin in A assumes a role in A | Identity allows `sts:AssumeRole` on `*`, trust policy names only `ec2.amazonaws.com` | **Deny** | A trust policy must allow the caller |
| 11 | Role in A decrypts with a key in A | Identity allows `kms:Decrypt`, key policy doesn't mention the role or the account | **Deny** | A key policy must allow the caller |

### Ask IAM instead of reasoning by hand

The policy simulator evaluates a principal's identity-based policies:

```bash
aws iam simulate-principal-policy \
  --policy-source-arn arn:aws:iam::111122223333:role/<ROLE_NAME> \
  --action-names s3:GetObject \
  --resource-arns 'arn:aws:s3:::<BUCKET_NAME>/report.csv' \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output text
```

`EvalDecision` is `allowed`, `explicitDeny` or `implicitDeny`. An `implicitDeny` means you need a grant; an `explicitDeny` means you need to find a statement. A simulation isn't the real request, so confirm the result by making the call.

> [!WARNING]
> Unverified: the simulator command and the worked examples weren't run against a live account. The examples are derived from the AWS evaluation pages in `sources`.

## Gotchas and limits

- **Adding an allow never fixes an explicit deny.** Read the error first: many AccessDenied messages name the policy type. See [decode-access-denied.md](../runbooks/decode-access-denied.md).
- **An SCP that allows something grants nothing.** The principal still needs an IAM policy.
- **A detached `FullAWSAccess` SCP denies everything not listed elsewhere.** An SCP layer needs a matching allow at every level from the root to the account.
- **`NotPrincipal` with `Deny` breaks bounded principals.** It denies every principal that has a permissions boundary, even the ones it lists. Use `ArnNotEquals` on `aws:PrincipalArn`.
- **RCPs cover only some services.** Check the [supported list](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_rcps.html) before relying on one.

## Security and cost notes

Boundaries aren't a complete cap when resource policies name users or sessions, or use a wildcard with `aws:PrincipalArn` (table above). If a boundary must hold, put an explicit `Deny` in it. IAM policy evaluation costs nothing.

## Related

- [policy-types.md](policy-types.md)
- [policy-grammar.md](policy-grammar.md)
- [permission-boundaries.md](permission-boundaries.md)
- [trust-policies.md](trust-policies.md)
- [AccessDenied matrix](../troubleshooting/access-denied-matrix.md)
- [KMS key policies](../../kms/key-policies.md)
