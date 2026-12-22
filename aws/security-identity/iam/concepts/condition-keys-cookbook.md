---
title: "IAM condition keys cookbook"
type: reference
status: draft
summary: "The condition keys worth knowing, when each one is missing from a request, and example conditions."
tags: [aws, iam, policies, conditions]
applies_to: ["AWS IAM global condition keys"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-single-vs-multi-valued-context-keys.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_condition_operators.html
owner: W1-06
---

# IAM condition keys cookbook

## Quick reference

The "Present when" column matters most. A missing key makes a positive operator fail and a negated operator succeed. See [policy-grammar.md](policy-grammar.md) for the full rules.

### Who is calling

| Key | Use it to | Present when |
|---|---|---|
| `aws:PrincipalOrgID` | Limit a resource to your organization | The caller's account is in an organization. Not for anonymous callers |
| `aws:PrincipalArn` | Match or exempt roles by ARN pattern | Every signed request. For a role session it holds the role ARN, not the session ARN |
| `aws:PrincipalTag/<key>` | [ABAC](abac.md) | The principal has that tag |
| `aws:PrincipalIsAWSService` | Exempt AWS services from a `Deny` | Every signed request. True only when a service calls as its own service principal |
| `aws:MultiFactorAuthPresent` | Require MFA | Only with temporary credentials. **Absent** for long-term access keys and for federated identities |
| `aws:TokenIssueTime` | [Revoke sessions](roles-and-sts.md) | Only with temporary credentials |

### Where the request came from

| Key | Use it to | Present when |
|---|---|---|
| `aws:SourceIp` | Match public IP ranges | **Absent** when the request uses a VPC endpoint |
| `aws:VpcSourceIp` | Match private IPs inside a VPC | Only through a VPC endpoint |
| `aws:SourceVpce` | Require a specific endpoint | Only through a VPC endpoint |
| `aws:SourceVpc` | Require a specific VPC | Only through a VPC endpoint |
| `aws:SecureTransport` | Require TLS | Always |
| `aws:CalledVia` | Allow an action only through a named service | Only when a supporting service calls onward with the caller's credentials |
| `aws:ViaAWSService` | Exempt those onward calls from a network `Deny` | Always |

### What is being asked for

| Key | Use it to | Present when |
|---|---|---|
| `aws:RequestedRegion` | Restrict Regions | Always. Global services such as IAM report `us-east-1` |
| `aws:ResourceTag/<key>` | Control access by the resource's tag | The resource has the tag and the action supports tag authorization |
| `aws:RequestTag/<key>` | Control tag values being set | The request passes that tag |
| `aws:TagKeys` | Control which tag keys are set | The action supports passing tags. Multivalued |

### Which resource a service is acting for

| Key | Use it to | Present when |
|---|---|---|
| `aws:SourceArn` | Accept a service only for one of your resources | A service principal calls directly on behalf of a resource |
| `aws:SourceAccount` | Accept a service only for your account | As above |
| `aws:SourceOrgID` | Accept a service only for your organization | As above, and the source account is in an organization |

## Examples

These are statement fragments. `Principal`, where shown, means the fragment is for a resource-based policy.

### Only my organization, and AWS services

```json
{
  "Sid": "DenyOutsideOrg",
  "Effect": "Deny",
  "Principal": "*",
  "Action": "s3:*",
  "Resource": ["arn:aws:s3:::<BUCKET_NAME>", "arn:aws:s3:::<BUCKET_NAME>/*"],
  "Condition": {
    "StringNotEqualsIfExists": { "aws:PrincipalOrgID": "o-exampleorgid" },
    "BoolIfExists": { "aws:PrincipalIsAWSService": "false" }
  }
}
```

A caller without an organization has no `aws:PrincipalOrgID`, and `IfExists` on a negated operator still matches, so the deny applies. Without the second line, the statement also blocks services that write to the bucket as themselves, such as log delivery.

### Require TLS

```json
{
  "Sid": "DenyPlainHttp",
  "Effect": "Deny",
  "Principal": "*",
  "Action": "s3:*",
  "Resource": ["arn:aws:s3:::<BUCKET_NAME>", "arn:aws:s3:::<BUCKET_NAME>/*"],
  "Condition": { "Bool": { "aws:SecureTransport": "false" } }
}
```

### Deny outside the corporate range or our VPC endpoint

```json
{
  "Sid": "DenyUnknownNetworks",
  "Effect": "Deny",
  "Action": "*",
  "Resource": "*",
  "Condition": {
    "NotIpAddressIfExists": { "aws:SourceIp": "203.0.113.0/24" },
    "StringNotEqualsIfExists": { "aws:SourceVpce": "vpce-0123456789abcdef0" },
    "Bool": { "aws:ViaAWSService": "false" }
  }
}
```

All three must match for the deny to apply:

| Request | `SourceIp` test | `SourceVpce` test | Result |
|---|---|---|---|
| From the office over the internet | No match | Match (absent) | Not denied |
| Through the named endpoint | Match (absent) | No match | Not denied |
| Through another endpoint | Match (absent) | Match | Denied |
| From elsewhere on the internet | Match | Match (absent) | Denied |

`aws:ViaAWSService` leaves out calls that a service such as CloudFormation or Athena makes with the user's credentials, which don't come from the user's network.

### Match a private IP range

```json
{
  "Condition": {
    "IpAddress": { "aws:VpcSourceIp": "10.0.1.0/24" },
    "StringEquals": { "aws:SourceVpce": "vpce-0123456789abcdef0" }
  }
}
```

Always pair `aws:VpcSourceIp` with an endpoint or VPC key. Private ranges overlap, so `10.0.1.0/24` also exists in other people's VPCs.

### MFA: `Bool` and `BoolIfExists` are different rules

`Deny` when `aws:MultiFactorAuthPresent` is `false`:

| Caller | Key in the request | `Bool` | `BoolIfExists` |
|---|---|---|---|
| IAM user, console, with MFA | `true` | Not denied | Not denied |
| IAM user, console, no MFA | `false` | Denied | Denied |
| IAM user, long-term access key | Absent | **Not denied** | Denied |
| Federated or Identity Center user | Absent | Not denied | **Denied**, even if the IdP required MFA |

Use `BoolIfExists` for IAM users. Don't attach it to federated roles; enforce MFA in the identity provider instead.

```json
{
  "Condition": { "BoolIfExists": { "aws:MultiFactorAuthPresent": "false" } }
}
```

### Allow KMS only through one service

```json
{
  "Effect": "Allow",
  "Action": ["kms:Decrypt", "kms:GenerateDataKey"],
  "Resource": "arn:aws:kms:us-east-1:111122223333:key/<KEY_ID>",
  "Condition": {
    "ForAnyValue:StringEquals": { "aws:CalledVia": "dynamodb.amazonaws.com" }
  }
}
```

`aws:CalledVia` is a list, so it needs a set operator. To test one position in the chain, use `aws:CalledViaFirst` or `aws:CalledViaLast`.

### Restrict tags on create

```json
{
  "Condition": {
    "StringEquals": { "aws:RequestTag/Environment": ["dev", "test"] },
    "ForAllValues:StringEquals": { "aws:TagKeys": ["Environment", "Owner"] },
    "Null": { "aws:TagKeys": "false" }
  }
}
```

### Accept a service only for my resource

```json
{
  "Effect": "Allow",
  "Principal": { "Service": "sns.amazonaws.com" },
  "Action": "sqs:SendMessage",
  "Resource": "arn:aws:sqs:us-east-1:111122223333:<QUEUE_NAME>",
  "Condition": {
    "ArnEquals": { "aws:SourceArn": "arn:aws:sns:us-east-1:111122223333:<TOPIC_NAME>" }
  }
}
```

If the source ARN has no account ID in it, as with S3 buckets, add `aws:SourceAccount`. Bucket names can be deleted and claimed by someone else.

> [!WARNING]
> Unverified: these fragments follow the documented behavior of each key, but weren't tested with live requests or run through Access Analyzer.

## Gotchas

- **`aws:SourceIp` with private addresses never matches.** It holds a public IP or it's absent.
- **`aws:RequestedRegion` controls the endpoint, not the effect.** A call in an allowed Region can still act in another one, for example by configuring replication. Region denies must exempt global services.
- **`aws:SourceArn` isn't the caller's ARN.** It's the resource a service acts for. For the caller, use `aws:PrincipalArn`.
- **`aws:SourceArn` in a statement with an IAM principal never matches**, because only service principals send it.
- **Tag keys are case-insensitive in `ResourceTag`, `RequestTag` and `PrincipalTag`, and case-sensitive as values of `aws:TagKeys`.** Protect a key with `StringEqualsIgnoreCase`.
- **`aws:UserAgent` and `aws:Referer` come from the client.** Never use them as a security control.

## Related

- [policy-grammar.md](policy-grammar.md)
- [policy-evaluation-logic.md](policy-evaluation-logic.md)
- [trust-policies.md](trust-policies.md)
- [Service control policies](../../../foundations/policies/scp/README.md)
- [S3 bucket policies](../../../storage/s3/policies/README.md)
