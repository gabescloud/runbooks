---
title: "Data formats"
type: index
status: draft
summary: "References for querying and editing JSON and YAML, and for regex across tools."
tags: [scripting, json, yaml, regex]
applies_to: []
last_verified: never
sources: []
owner: W1-01
---

# Data formats

## Purpose

Querying and editing the structured text that cloud CLIs and config files produce.

## How this section is organized

One reference per tool, each with sample input and real output.

## Scope boundaries

AWS CLI `--query` (JMESPath) is a different language, covered in `aws/tooling/cli-query-and-output.md`. KQL is covered in `azure/`.

## Contents

| Item | Description |
|---|---|
| [`jq-cookbook.md`](jq-cookbook.md) | JSON: filter, reshape and export |
| [`yq-cookbook.md`](yq-cookbook.md) | YAML: read and edit in place |
| [`regex-cheatsheet.md`](regex-cheatsheet.md) | ERE, PCRE and .NET compared, with tested patterns |
