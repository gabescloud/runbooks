---
title: "Bash"
type: index
status: draft
summary: "Bash standards, pitfalls, a starter script and two libraries."
tags: [scripting, bash]
applies_to: []
last_verified: never
sources: []
owner: W1-01
---

# Bash

## Purpose

How to write Bash that fails loudly instead of quietly.

## How this section is organized

Read `standards.md` first, then copy `script-template.sh`. Use `pitfalls.md` when a script does something you can't explain.

## Scope boundaries

Everyday shell use (pipes, job control, profiles) is in `linux/fundamentals/shell-essentials.md`.

## Contents

| Item | Description |
|---|---|
| [`standards.md`](standards.md) | The rules, and why each one exists |
| [`pitfalls.md`](pitfalls.md) | Silent failures, each demonstrated with a safe pattern |
| [`script-template.sh`](script-template.sh) | Starter with strict mode, options, logging, cleanup and dry run |
| [`lib/`](lib/) | Libraries to source: logging and retry |
