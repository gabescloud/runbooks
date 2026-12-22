---
title: "AWS tooling"
type: index
status: draft
summary: "How you talk to AWS: CLI, CloudShell, SDKs, PowerShell and the console."
tags: [aws, tooling, index]
applies_to: ["AWS CLI v2", "boto3", "AWS Tools for PowerShell v5"]
last_verified: never
sources: []
owner: W1-06
---

# AWS tooling

## Purpose

This section covers the tools for working with AWS: how to install them, sign in, get useful output and avoid their traps. It's for anyone who runs commands or scripts against an AWS account. The `cli.md` file of each service assumes this material and covers only that service's commands.

## How this section is organized

One file per tool, except for the AWS CLI, which has three. If you're new, start with [cli-setup-and-profiles.md](cli-setup-and-profiles.md). The PowerShell and boto3 guides build on the same profiles.

| You want to | Start with |
|---|---|
| Sign in from a laptop | [cli-setup-and-profiles.md](cli-setup-and-profiles.md) |
| Run one command without installing anything | [cloudshell.md](cloudshell.md) |
| Get one value out of a large response | [cli-query-and-output.md](cli-query-and-output.md) |
| Write a program | [sdk-boto3.md](sdk-boto3.md) |

## Scope boundaries

| Topic | Where |
|---|---|
| Which identity to use, and how roles work | [IAM concepts](../security-identity/iam/concepts/README.md) |
| Python script structure and multi-account scripts | [scripting/python/](../../scripting/python/README.md) |
| Bash standards | [scripting/bash/](../../scripting/bash/README.md) |
| `jq` in depth | [jq-cookbook.md](../../scripting/data-formats/jq-cookbook.md) |
| Infrastructure as code | [iac/](../../iac/README.md) |

## Contents

| File | What it covers |
|---|---|
| [aws-tools-for-powershell.md](aws-tools-for-powershell.md) | Modular install, SSO, cmdlet naming and the pipeline |
| [cli-cookbook.md](cli-cookbook.md) | Everyday commands: identity, Regions, tags, waiters and dry runs |
| [cli-query-and-output.md](cli-query-and-output.md) | Filters, JMESPath, output formats, pagination and `jq` |
| [cli-setup-and-profiles.md](cli-setup-and-profiles.md) | Config files, precedence, SSO and role profiles |
| [cloudshell.md](cloudshell.md) | What persists, limits, VPC environments and file transfer |
| [console-productivity.md](console-productivity.md) | Multi-session, unified search and Resource Explorer |
| [sdk-boto3.md](sdk-boto3.md) | Sessions, paginators, waiters, retries and errors in Python |
