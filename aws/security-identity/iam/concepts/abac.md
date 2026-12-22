---
title: "Attribute-based access control in AWS"
type: guide
status: draft
summary: "Granting access by matching tags on principals and resources, and keeping people from editing the tags that grant it."
tags: [aws, iam, abac, tagging]
applies_to: ["AWS IAM", "AWS STS", "IAM Identity Center"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-single-vs-multi-valued-context-keys.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_saml_assertions.html
owner: W1-06
---

# Attribute-based access control in AWS

## Overview

Attribute-based access control (ABAC) grants access when a tag on the caller matches a tag on the resource. One policy can then serve every team, and a new project needs tags instead of a new policy. The trade is that tags become a security control, so who can change them matters as much as who can attach policies.

## How it works

A policy compares two values at request time:

```json
{
  "Effect": "Allow",
  "Action": ["ec2:StartInstances", "ec2:StopInstances"],
  "Resource": "arn:aws:ec2:*:*:instance/*",
  "Condition": {
    "StringEquals": { "aws:ResourceTag/team": "${aws:PrincipalTag/team}" }
  }
}
```

`${aws:PrincipalTag/team}` is replaced with the caller's tag. If the caller has no `team` tag, the variable doesn't resolve and the statement doesn't match. If the resource has no tag, `StringEquals` fails. Both cases end in a deny, which is what you want.

Principal tags come from two places:

- **Tags on the IAM role or user.** Everyone who uses the role has the same values.
- **Session tags**, passed when the role is assumed. One role can serve many people with different values. A session tag overrides a role tag with the same key.

### Session tags from the identity provider

The identity provider sends attributes in the SAML assertion or OIDC token, and AWS turns them into session tags:

| Path | How attributes arrive |
|---|---|
| IAM Identity Center | Turn on attributes for access control and map directory attributes to tag keys |
| SAML direct to IAM | Assertion attributes named `https://aws.amazon.com/SAML/Attributes/PrincipalTag:<key>` |
| `AssumeRole` | The `--tags` parameter, set by the caller |

The role's trust policy must allow `sts:TagSession`. In the last row the caller picks the values, so the trust policy has to limit them with `aws:RequestTag`. Otherwise anyone who can assume the role can claim to be on any team.

## Key decisions and trade-offs

| Choose | When | Watch for |
|---|---|---|
| ABAC | Many teams or projects with the same shape of access | Every resource must be tagged correctly |
| One role per team (RBAC) | A few teams, or access that differs in kind | Policies multiply |
| Separate accounts | Strong isolation is needed | See [multi-account-strategy.md](../../../foundations/multi-account-strategy.md) |

Accounts isolate better than tags. Use ABAC inside an account, for things that belong together.

## Common tasks

### Build a complete ABAC policy

Four statements work together: act on your team's resources, create resources only with your team's tag, never change the tag, and never retag another team's resource.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "UseOwnTeamSecrets",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue",
        "secretsmanager:PutSecretValue",
        "secretsmanager:TagResource"
      ],
      "Resource": "*",
      "Condition": {
        "StringEquals": { "aws:ResourceTag/team": "${aws:PrincipalTag/team}" }
      }
    },
    {
      "Sid": "CreateWithOwnTeamTag",
      "Effect": "Allow",
      "Action": ["secretsmanager:CreateSecret", "secretsmanager:TagResource"],
      "Resource": "*",
      "Condition": {
        "StringEquals": { "aws:RequestTag/team": "${aws:PrincipalTag/team}" }
      }
    },
    {
      "Sid": "NeverChangeTheTeamTag",
      "Effect": "Deny",
      "Action": ["secretsmanager:TagResource", "secretsmanager:UntagResource"],
      "Resource": "*",
      "Condition": {
        "ForAnyValue:StringEqualsIgnoreCase": { "aws:TagKeys": "team" },
        "StringNotEquals": { "aws:RequestTag/team": "${aws:PrincipalTag/team}" }
      }
    },
    {
      "Sid": "NoTakeover",
      "Effect": "Deny",
      "Action": "secretsmanager:TagResource",
      "Resource": "*",
      "Condition": {
        "StringNotEquals": { "aws:ResourceTag/team": "${aws:PrincipalTag/team}" },
        "Null": { "aws:ResourceTag/team": "false" }
      }
    }
  ]
}
```

`NoTakeover` is easy to forget. Creating a secret with tags needs `TagResource`, and without this deny the same permission lets someone put their own team's tag on another team's secret and take it over. Untagged secrets can still be claimed, so tag existing resources before you switch ABAC on.

### Stop people editing their own tags

A user who can tag their own role can grant themselves any team. Deny it in an SCP so that account administrators can't undo it:

```json
{
  "Sid": "ProtectAccessTags",
  "Effect": "Deny",
  "Action": ["iam:TagRole", "iam:UntagRole", "iam:TagUser", "iam:UntagUser"],
  "Resource": "*",
  "Condition": {
    "ForAnyValue:StringEqualsIgnoreCase": { "aws:TagKeys": ["team"] },
    "ArnNotLike": { "aws:PrincipalArn": "arn:aws:iam::*:role/platform/<ADMIN_ROLE>" }
  }
}
```

`CreateRole` and `CreateUser` accept tags too. People who can create roles need the same limit there, with a condition on `aws:RequestTag/team`.

### Limit the tags a caller can claim

In the role's trust policy, pin the allowed value for each caller:

```json
{
  "Effect": "Allow",
  "Principal": { "AWS": "arn:aws:iam::444455556666:role/<ROLE_NAME>" },
  "Action": ["sts:AssumeRole", "sts:TagSession"],
  "Condition": {
    "StringEquals": { "aws:RequestTag/team": "payments" }
  }
}
```

> [!WARNING]
> Unverified: these policies weren't tested with live requests or run through Access Analyzer. Test both the allowed and the denied path for each service, because tag support differs by action.

## Gotchas and limits

- **Not every action supports `aws:ResourceTag`.** Check the service's page in the Service Authorization Reference. `Describe*` and `List*` calls usually don't, so people still see everything.
- **Some services use their own tag keys** alongside the global ones, for example `ec2:ResourceTag` and `s3:ExistingObjectTag`.
- **`aws:TagKeys` values are case-sensitive and tag keys in `aws:ResourceTag/<key>` aren't.** A deny on `team` that uses `StringEquals` misses `Team`, and the grant still honors it. Use `StringEqualsIgnoreCase`.
- **Tag values are case-sensitive.** `Payments` and `payments` don't match.
- **Up to 50 session tags**, with keys to 128 characters and values to 256 ([source](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html)).

## Security and cost notes

Once tags grant access, every permission named `TagResource`, `CreateTags` or `Untag*` is a privilege-granting permission. Include them in access reviews.

## Related

- [policy-grammar.md](policy-grammar.md)
- [condition-keys-cookbook.md](condition-keys-cookbook.md)
- [roles-and-sts.md](roles-and-sts.md)
- [Tagging strategy](../../../foundations/tagging-strategy.md)
- [Permission set design](../../identity-center/permission-set-design.md)
