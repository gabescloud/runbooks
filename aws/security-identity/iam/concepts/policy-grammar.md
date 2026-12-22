---
title: "IAM policy grammar"
type: guide
status: draft
summary: "The JSON policy language: statement elements, policy variables, and the condition operators that behave unexpectedly."
tags: [aws, iam, policies, json]
applies_to: ["AWS IAM policy language version 2012-10-17"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_grammar.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_condition_operators.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-single-vs-multi-valued-context-keys.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_principal.html
owner: W1-06
---

# IAM policy grammar

## Overview

A policy is a list of statements. Each one says: for these actions, on these resources, under these conditions, allow or deny. The language is small. Nearly all mistakes come from the `Not*` elements and from conditions on keys that aren't in the request.

## How it works

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadOwnPrefix",
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::<BUCKET_NAME>/${aws:PrincipalTag/team}/*",
      "Condition": {
        "Bool": { "aws:SecureTransport": "true" }
      }
    }
  ]
}
```

| Element | Meaning | Notes |
|---|---|---|
| `Version` | Language version, not your revision | Always `2012-10-17`. Leave it out and you get `2008-10-17`, where `${...}` is literal text |
| `Effect` | `Allow` or `Deny` | Required, case-sensitive |
| `Action` | `service:Operation`, wildcards allowed | Not always the API name: S3 `ListObjectsV2` needs `s3:ListBucket` |
| `Resource` | ARNs, wildcards allowed | Some actions support only `"*"` |
| `Principal` | Who, in resource-based policies only | No partial wildcards in an ARN |
| `Condition` | Tests on request context keys | All must pass |

A statement matches only if every element matches. Within a statement:

- Several values for one key are **OR**.
- Several keys, or several operators, are **AND**.
- With a negated operator such as `StringNotEquals`, several values mean **none of these**.

To OR two different keys, write two statements.

### The `Not` elements

`NotAction` and `NotResource` match everything except the list. They don't deny the list.

- `Deny` with `NotAction` means "block everything except these". This is the standard shape for Region guardrails and for requiring MFA.
- `Allow` with `NotAction` means "grant everything except these", including services AWS launches later. Avoid it.

### Policy variables

`${aws:username}`, `${aws:PrincipalTag/team}` and similar are replaced from the request context at evaluation time. They work in `Resource` and in condition values, and need `Version` `2012-10-17`.

If the key is missing, the variable doesn't resolve and the statement doesn't match. For an `Allow` that fails closed. For a `Deny` it means the deny silently doesn't apply. You can supply a default: `${aws:PrincipalTag/team, 'none'}`. Multivalued keys can't be variables. Write a literal `*`, `?` or `$` as `${*}`, `${?}` or `${$}`.

### Missing keys and `IfExists`

A key that isn't in the request makes most operators false:

| Operator | Key missing |
|---|---|
| `StringEquals`, `StringLike`, `Bool`, `IpAddress`, `ArnLike` | No match |
| `StringNotEquals`, `NotIpAddress`, `ArnNotLike` and other negated operators | **Match** |
| Any operator with `IfExists` | **Match** |
| `Null: {"key": "true"}` | **Match** |
| `Null: {"key": "false"}` | No match |

`IfExists` means "if the key is there, test it; if not, treat the test as passed". In a `Deny`, that makes the rule stricter. In an `Allow`, it makes the rule looser.

### `ForAnyValue`, `ForAllValues` and the empty set

Some keys, such as `aws:TagKeys`, hold a list. A set operator says how to compare it:

| Operator | True when | Key missing or empty |
|---|---|---|
| `ForAnyValue:` | At least one request value matches | False |
| `ForAllValues:` | Every request value matches | **True** |

"Every value matches" is true of a list with no values. This statement looks like it requires approved tag keys, and also allows a request with no tags at all:

```json
{
  "Effect": "Allow",
  "Action": "ec2:RunInstances",
  "Resource": "arn:aws:ec2:*:*:instance/*",
  "Condition": {
    "ForAllValues:StringEquals": { "aws:TagKeys": ["Owner", "Environment"] }
  }
}
```

Require the key to exist as well:

```json
{
  "Condition": {
    "ForAllValues:StringEquals": { "aws:TagKeys": ["Owner", "Environment"] },
    "Null": { "aws:TagKeys": "false" }
  }
}
```

That now requires at least one approved tag and no others. To require a specific tag, test `aws:RequestTag/Owner`.

## Key decisions and trade-offs

| Need | Write | Not |
|---|---|---|
| Deny unless MFA was used | `Deny` with `BoolIfExists` = `false` | `Bool` = `false`, which misses requests without the key |
| Allow only with MFA | `Allow` with `Bool` = `true` | `BoolIfExists` = `true`, which allows requests without the key |
| Match one of several ARN patterns | `ArnLike` | `StringLike`, where `*` can cross the colons |
| Limit which tags can be set | `ForAllValues` plus `Null` | `ForAllValues` alone |
| Block a protected tag key | `Deny` with `ForAnyValue:StringEqualsIgnoreCase` | `StringEquals`, because `aws:TagKeys` values are case-sensitive |

## Common tasks

### Check a policy before you attach it

```bash
aws accessanalyzer validate-policy \
  --policy-type IDENTITY_POLICY \
  --policy-document file://policy.json \
  --query 'findings[].[findingType,issueCode,findingDetails]' --output text
```

No output means no findings. Trust policies need `--policy-type RESOURCE_POLICY --validate-policy-resource-type AWS::IAM::AssumeRolePolicyDocument`. For every policy in this repo, use [validate_policies.py](../scripts/validate_policies.py).

### Find the condition keys an action supports

Look in the [Service Authorization Reference](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_actions-resources-contextkeys.html). If a key isn't listed for the action and isn't a global key, it won't be in the request, and the missing-key table above decides what happens.

> [!WARNING]
> Unverified: the `validate-policy` command and the policy examples here weren't run through Access Analyzer.

## Gotchas and limits

- **Don't use set operators on single-valued keys.** `ForAllValues:StringEquals` on `aws:PrincipalOrgID` is true for a caller with no organization.
- **`s3:ListBucket` applies to the bucket ARN and `s3:GetObject` to `bucket/*`.** One statement with one ARN can't cover both.
- **Actions aren't case-sensitive; most condition values are.** The tag key in `aws:ResourceTag/Env` isn't case-sensitive, but its value is.
- **`"Principal": "*"` is everyone, including anonymous callers.** Add a condition, or name an account.
- **Condition values are strings.** Write `"true"` and `"3600"` in quotes.
- **Size limits** are in [policy-types.md](policy-types.md).

## Security and cost notes

`Allow` with `NotAction`, `NotResource` or `NotPrincipal` grants an open-ended set that grows over time. Treat each one as a finding in review.

## Related

- [condition-keys-cookbook.md](condition-keys-cookbook.md)
- [policy-evaluation-logic.md](policy-evaluation-logic.md)
- [abac.md](abac.md)
- [Identity-based policy examples](../policies/identity-based/README.md)
