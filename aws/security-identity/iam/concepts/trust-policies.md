---
title: "IAM role trust policies"
type: guide
status: draft
summary: "Who may assume a role: principal types, the confused deputy problem, OIDC scoping, and what trusting an account means."
tags: [aws, iam, sts, oidc, security]
applies_to: ["AWS IAM", "AWS STS", "GitHub Actions OIDC"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements_principal.html
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_oidc_secure-by-default.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-idp_oidc.html
  - https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html
  - https://docs.github.com/en/actions/reference/security/oidc
owner: W1-06
---

# IAM role trust policies

## Overview

A trust policy is a resource-based policy whose resource is the role itself. It decides who can become the role. The role's permissions can be perfect and still be handed to the wrong caller if this document is loose, so review it first.

## How it works

When someone calls an `AssumeRole*` API, STS evaluates the trust policy with the caller as the principal. There's no `Resource` element, because the resource is always this role. The `Action` depends on how the caller proves itself:

| Caller | `Principal` | `Action` |
|---|---|---|
| IAM role or user | `"AWS": "arn:aws:iam::444455556666:role/<ROLE_NAME>"` | `sts:AssumeRole` |
| Whole account | `"AWS": "arn:aws:iam::444455556666:root"` | `sts:AssumeRole` |
| AWS service | `"Service": "ec2.amazonaws.com"` | `sts:AssumeRole` |
| OIDC provider | `"Federated": "arn:aws:iam::111122223333:oidc-provider/<ISSUER_HOST>"` | `sts:AssumeRoleWithWebIdentity` |
| SAML provider | `"Federated": "arn:aws:iam::111122223333:saml-provider/<NAME>"` | `sts:AssumeRoleWithSAML` |

Add `sts:TagSession` if callers pass session tags, and `sts:SetSourceIdentity` if they set a source identity.

### What trusting an account root delegates

`arn:aws:iam::444455556666:root` doesn't mean the root user. It means the whole account. You're letting that account's administrators decide who gets in: any user or role there with `sts:AssumeRole` on your role can use it, including roles created next year.

| Trust | Who can assume | Caller also needs an identity policy? |
|---|---|---|
| Another account's `:root` | Anyone that account's IAM allows | Yes |
| Another account's role ARN | That role only | Yes, cross-account always needs both sides |
| Your own account's `:root` | Anyone your IAM allows | Yes |
| A user or role in your own account | That principal only | No |

The last row surprises people. In the same account, naming a principal in the trust policy is a complete grant.

### The confused deputy

A deputy is a party that acts for several customers. If it can assume your role, another of its customers might get it to act on *your* role by giving it your role ARN. Role ARNs aren't secret. Two versions of this problem have two fixes:

- **A third-party vendor** assumes roles in many customer accounts. Require `sts:ExternalId`, with a value that the vendor generates uniquely for each customer. The vendor sends it only when working for you.
- **An AWS service** acts for every AWS account. Require `aws:SourceArn` or `aws:SourceAccount`, so the service can use the role only for your resources.

An external ID identifies which customer the vendor is working for. It isn't a password, and it does nothing if you choose it and reuse it, or if the vendor lets customers type in any value.

## Key decisions and trade-offs

| Option | Pick it when | Cost |
|---|---|---|
| Name a role ARN | You know the exact caller | Breaks if that role is deleted and recreated |
| Trust `:root` with `ArnLike` on `aws:PrincipalArn` | Callers match a pattern, such as Identity Center roles with generated suffixes | The pattern must be tight |
| Trust `:root` alone | The other account is yours and well governed | Its administrators control access |
| Trust `"*"` with `aws:PrincipalOrgID` | Every account in the organization should have access | One missing condition makes it public |

## Common tasks

### A vendor role with an external ID

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "AWS": "arn:aws:iam::444455556666:role/<VENDOR_ROLE>" },
      "Action": "sts:AssumeRole",
      "Condition": { "StringEquals": { "sts:ExternalId": "<VENDOR_SUPPLIED_ID>" } }
    }
  ]
}
```

### A service role limited to your account

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "Service": "scheduler.amazonaws.com" },
      "Action": "sts:AssumeRole",
      "Condition": { "StringEquals": { "aws:SourceAccount": "111122223333" } }
    }
  ]
}
```

Not every service sends these keys when it assumes a role. Check the service's documentation first, because a condition on a key that's never sent blocks the service completely.

### GitHub Actions through OIDC

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::111122223333:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:<ORG>/<REPO>:environment:production"
        }
      }
    }
  ]
}
```

Every GitHub customer shares one issuer, so `aud` alone would let any workflow on GitHub assume the role. The `sub` claim is what ties the role to your repository. Its default formats are:

| Job | `sub` |
|---|---|
| Uses an environment | `repo:<ORG>/<REPO>:environment:<NAME>` |
| Pull request | `repo:<ORG>/<REPO>:pull_request` |
| Branch | `repo:<ORG>/<REPO>:ref:refs/heads/<BRANCH>` |
| Tag | `repo:<ORG>/<REPO>:ref:refs/tags/<TAG>` |

> [!IMPORTANT]
> Repositories created, renamed or transferred after July 15, 2026 use an immutable format with numeric IDs: `repo:<ORG>@<ORG_ID>/<REPO>@<REPO_ID>:ref:refs/heads/<BRANCH>`. A trust policy in the old format rejects them. Older repositories keep the old format unless their owner opts in ([GitHub's OIDC reference](https://docs.github.com/en/actions/reference/security/oidc)).

The full setup is in [set-up-github-actions-oidc.md](../runbooks/set-up-github-actions-oidc.md).

### Read a role's trust policy

```bash
aws iam get-role --role-name <ROLE_NAME> --query Role.AssumeRolePolicyDocument
```

> [!WARNING]
> Unverified: these policies and the command weren't run against a live account or through Access Analyzer.

## Gotchas and limits

- **A role ARN is saved as an internal ID.** If the trusted role is deleted, the trust policy shows an opaque ID instead of the ARN. Recreating a role with the same name doesn't restore trust; save the trust policy again with the ARN.
- **No partial wildcards in `Principal`.** `role/team-*` isn't valid. Trust the account and put the pattern in `aws:PrincipalArn`.
- **IAM rejects unscoped trust for known shared OIDC providers.** For GitHub it requires a condition on `sub` or `job_workflow_ref`, and for `gitlab.com` on `sub`. Without one, creating or editing the role fails with `MalformedPolicyDocument`. Existing roles aren't checked until someone edits them, so old loose ones still exist. The check needs a condition to be present; it doesn't promise that the condition is tight.
- **`repo:<ORG>/*` in `StringLike` trusts every repository in the organization**, including new ones and pull request jobs.
- **Custom `sub` templates replace the default format.** Change the trust policy before the template.
- **Trust policies are limited to 2,048 characters** by default and 8,192 at most ([source](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_iam-quotas.html)).

## Security and cost notes

`iam:UpdateAssumeRolePolicy` on a privileged role is equivalent to having the role. Restrict it as tightly as `iam:AttachRolePolicy`.

## Related

- [roles-and-sts.md](roles-and-sts.md)
- [condition-keys-cookbook.md](condition-keys-cookbook.md)
- [Trust policy examples](../policies/trust/README.md)
- [Create a cross-account role](../runbooks/create-cross-account-role.md)
- [Assume-role failures](../troubleshooting/assume-role-failures.md)
