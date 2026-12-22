---
title: "Scripting"
type: index
status: draft
summary: "Language standards and reusable building blocks for Bash, PowerShell, Python and data formats."
tags: [scripting]
applies_to: []
last_verified: never
sources: []
owner: W1-01
---

# Scripting

## Purpose

The standards every script in this repo follows, plus the templates and libraries to build from.

## How this section is organized

One folder per language, each with a `standards.md` and a starter template, and one folder for the data formats every language meets.

## Scope boundaries

Scripts that do a job live with their domain, for example `linux/scripts/` or `aws/cost/scripts/`. Installing and configuring cloud CLIs is covered in `aws/tooling/` and `azure/tooling/`.

## Contents

| Item | Description |
|---|---|
| [`bash/`](bash/) | Bash standards, pitfalls, starter script and libraries |
| `powershell/` | PowerShell standards, error handling, remoting, modules and tests (planned, W1-02) |
| `python/` | Python standards, cloud SDK patterns and starter tools (planned, W1-02) |
| [`data-formats/`](data-formats/) | jq, yq and regex references |
