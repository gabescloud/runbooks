---
title: "IAM permissions boundaries"
type: guide
status: draft
summary: "Letting teams create their own roles without letting them create administrators."
tags: [aws, iam, delegation, security]
applies_to: ["AWS IAM"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_boundaries.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic_policy-eval-denyallow.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_iam-condition-keys.html
owner: W1-06
---

# IAM permissions boundaries

## Overview

Anyone who can create a role and attach policies to it can create an administrator. A permissions boundary breaks that link: it's a managed policy that sets the most a user or role can ever do. You then let a team create roles freely, on the condition that every role carries the boundary.

## How it works

The effective permissions are the overlap between the identity-based policies and the boundary:

| Identity policy allows | Boundary allows | Result |
|---|---|---|
| `s3:*`, `iam:*` | `s3:*`, `ec2:*` | `s3:*` |
| `ec2:*` | Nothing for EC2 | Nothing |
| Nothing | `s3:*` | Nothing: a boundary doesn't grant |

A `Deny` in either one wins. SCPs still apply on top.

The boundary is an attribute of the user or role, set by its own API and separate from attached policies. The condition key `iam:PermissionsBoundary` holds the boundary's ARN in calls that create or modify the identity. That key makes delegation possible, because you can allow `iam:CreateRole` only when the right boundary is included.

### Where the cap leaks

A boundary limits what identity-based policies grant. A resource-based policy in the same account that names an IAM user ARN or a role session ARN isn't limited by the boundary's missing allows. A grant to a role ARN is limited. If something must never happen, write it as a `Deny` in the boundary. The full table is in [policy-evaluation-logic.md](policy-evaluation-logic.md).

## Key decisions and trade-offs

| Tool | Applies to | Pick it when |
|---|---|---|
| SCP | Every principal in an account or OU | The limit is the same for everyone in the account |
| Permissions boundary | The users and roles that carry it | Limits differ inside one account, or a team manages its own roles |
| Session policy | One session | A broker hands out reduced access per request |

If each team has its own account, SCPs may be all you need. Boundaries matter most in shared accounts.

A boundary can list what's allowed, or allow `*` and deny specific things. An allow list is safer and needs upkeep. With the second form, new services are available immediately, and the deny list has to cover every escalation path.

## Common tasks

### Delegate role creation

Attach this to the team's role. The team can create and manage roles only under its own path, and only with the boundary:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ManageRolesOnlyWithBoundary",
      "Effect": "Allow",
      "Action": [
        "iam:CreateRole",
        "iam:AttachRolePolicy",
        "iam:DetachRolePolicy",
        "iam:PutRolePolicy",
        "iam:DeleteRolePolicy",
        "iam:PutRolePermissionsBoundary"
      ],
      "Resource": "arn:aws:iam::111122223333:role/app/*",
      "Condition": {
        "StringEquals": {
          "iam:PermissionsBoundary": "arn:aws:iam::111122223333:policy/platform/developer-boundary"
        }
      }
    },
    {
      "Sid": "ManageRolesNoBoundaryKey",
      "Effect": "Allow",
      "Action": [
        "iam:GetRole",
        "iam:DeleteRole",
        "iam:UpdateAssumeRolePolicy",
        "iam:TagRole",
        "iam:ListRolePolicies",
        "iam:ListAttachedRolePolicies"
      ],
      "Resource": "arn:aws:iam::111122223333:role/app/*"
    },
    {
      "Sid": "PassOwnRoles",
      "Effect": "Allow",
      "Action": "iam:PassRole",
      "Resource": "arn:aws:iam::111122223333:role/app/*",
      "Condition": {
        "StringEquals": { "iam:PassedToService": ["lambda.amazonaws.com", "ecs-tasks.amazonaws.com"] }
      }
    },
    {
      "Sid": "NeverRemoveTheBoundary",
      "Effect": "Deny",
      "Action": "iam:DeleteRolePermissionsBoundary",
      "Resource": "*"
    },
    {
      "Sid": "NeverEditTheBoundary",
      "Effect": "Deny",
      "Action": [
        "iam:CreatePolicyVersion",
        "iam:DeletePolicy",
        "iam:DeletePolicyVersion",
        "iam:SetDefaultPolicyVersion"
      ],
      "Resource": "arn:aws:iam::111122223333:policy/platform/*"
    }
  ]
}
```

What each part prevents:

- **The condition on `PutRolePolicy` and `AttachRolePolicy`** means that the team can add permissions only to roles that already have the boundary. Without it, they could edit an older role that has none.
- **The path** keeps them away from platform roles.
- **`PassOwnRoles`** stops them giving a more powerful role to a Lambda function and running code as that role.
- **The two `Deny` statements** stop them removing the boundary or rewriting it.

The boundary itself must repeat these rules. Otherwise a role that the team creates could do what the team can't. A complete one is in [developer-boundary.json](../policies/permission-boundaries/developer-boundary.json).

### Create a role with a boundary

```bash
aws iam create-role \
  --path /app/ \
  --role-name <ROLE_NAME> \
  --assume-role-policy-document file://trust.json \
  --permissions-boundary arn:aws:iam::111122223333:policy/platform/developer-boundary
```

In Terraform, set `permissions_boundary` on `aws_iam_role`. In CDK, apply it to a whole app or stage so that generated roles get it as well.

### Find roles without the boundary

`list-roles` doesn't return boundaries, so ask for each role:

```bash
aws iam list-roles --path-prefix /app/ --query 'Roles[].RoleName' --output text |
  tr '\t' '\n' |
  while read -r role; do
    b=$(aws iam get-role --role-name "$role" \
      --query 'Role.PermissionsBoundary.PermissionsBoundaryArn' --output text)
    printf '%s\t%s\n' "$role" "$b"
  done
```

`None` in the second column means that the role has no boundary.

> [!WARNING]
> Unverified: the policy and commands weren't run against a live account. Before rollout, test that the team can't create a role without the boundary, remove it, or pass a role from outside its path.

## Gotchas and limits

- **AccessDenied on `CreateRole` usually means that the tool didn't send the boundary.** Check the Terraform or CDK configuration before you change the policy.
- **A boundary takes effect at once.** Adding one to a role in use can break the workload. Compare it with the role's last-accessed data first.
- **One boundary per identity.** You can't stack them.
- **The boundary must be a managed policy**, with the managed policy size limit. See [policy-types.md](policy-types.md).
- **`NotPrincipal` with `Deny`** in a resource policy blocks every identity that has a boundary. Use `aws:PrincipalArn` with `ArnNotEquals`.

## Security and cost notes

Write access to the boundary policy is administrator access for everyone it caps. Keep it under a protected path and guard it with an SCP. See [protect-platform-roles.json](../../../foundations/policies/scp/protect-platform-roles.json).

## Related

- [policy-evaluation-logic.md](policy-evaluation-logic.md)
- [policy-types.md](policy-types.md)
- [Boundary policy examples](../policies/permission-boundaries/README.md)
- [Service control policies](../../../foundations/policies/scp/README.md)
