---
title: "IAM concepts"
type: index
status: draft
summary: "How AWS IAM works: evaluation, policy language, roles, trust and delegation."
tags: [aws, iam, index]
applies_to: ["AWS IAM"]
last_verified: never
sources: []
owner: W1-06
---

# IAM concepts

## Purpose

These guides explain how AWS decides whether a request is allowed, and how to design identities and policies around that. They're for engineers who write or debug IAM policies. The policy files, runbooks and troubleshooting guides in the rest of the repo assume this material and link back to it.

## How this section is organized

One idea per file. If you're new to IAM, read them in this order:

1. [policy-evaluation-logic.md](policy-evaluation-logic.md) and [policy-types.md](policy-types.md): how decisions are made.
2. [policy-grammar.md](policy-grammar.md) and [condition-keys-cookbook.md](condition-keys-cookbook.md): how to write the JSON.
3. [identity-choices.md](identity-choices.md), [roles-and-sts.md](roles-and-sts.md) and [trust-policies.md](trust-policies.md): who is calling.
4. [abac.md](abac.md) and [permission-boundaries.md](permission-boundaries.md): scaling and delegating.

## Scope boundaries

| Topic | Where |
|---|---|
| Ready-to-use policy JSON | [../policies/](../policies/README.md) |
| Step-by-step procedures | [../runbooks/](../runbooks/README.md) |
| AccessDenied and assume-role failures | [../troubleshooting/](../troubleshooting/README.md) |
| SCP and RCP files | [aws/foundations/policies/](../../../foundations/policies/README.md) |
| Identity Center setup | [../../identity-center/](../../identity-center/README.md) |
| KMS key policies | [../../kms/key-policies.md](../../kms/key-policies.md) |

## Contents

| File | What it covers |
|---|---|
| [abac.md](abac.md) | Access by matching tags, session tags, and protecting the tags |
| [condition-keys-cookbook.md](condition-keys-cookbook.md) | High-value condition keys, when they're missing, and examples |
| [identity-choices.md](identity-choices.md) | Identity Center, roles, Roles Anywhere or an IAM user |
| [permission-boundaries.md](permission-boundaries.md) | Delegating role creation safely |
| [policy-evaluation-logic.md](policy-evaluation-logic.md) | How allow and deny combine, with worked examples |
| [policy-grammar.md](policy-grammar.md) | Statement elements, variables and condition operators |
| [policy-types.md](policy-types.md) | Every policy type, where it attaches, and size limits |
| [roles-and-sts.md](roles-and-sts.md) | Sessions, duration, chaining, tags and revocation |
| [trust-policies.md](trust-policies.md) | Who may assume a role, confused deputy and OIDC scoping |
