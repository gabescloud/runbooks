---
title: "Bash libraries"
type: index
status: draft
summary: "Sourceable Bash functions for logging and retries."
tags: [scripting, bash]
applies_to: []
last_verified: never
sources: []
owner: W1-01
---

# Bash libraries

## Purpose

Small functions that most scripts need. Source them; don't run them.

## How this section is organized

One file per concern, with usage in each file's header. Copy a library next to the script that uses it, so the script works outside this repo.

## Scope boundaries

Anything that needs more than these should probably be written in Python.

## Contents

| Item | Description |
|---|---|
| [`logging.sh`](logging.sh) | Leveled, timestamped messages on stderr, plus `die` |
| [`retry.sh`](retry.sh) | Retry with exponential backoff, full jitter and codes that stop at once |
