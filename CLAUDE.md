# Agent rules

Rules for every agent working on the IT Master Repo. Put this file at the repo root as `CLAUDE.md`, where Claude Code loads it automatically, or paste it into a project's instructions.

Two inputs drive the work: `OUTLINE.md` lists every folder and file with what each must cover, and a package brief in `plan/` says which of those files are yours. Correctness beats coverage: one accurate runbook is worth more than ten plausible ones.

## Ground rules

1. **Never invent.** Check every CLI flag, API field, condition key, cmdlet parameter, limit and default against official documentation, and list the URLs in `sources`. If you can't verify something, keep it and mark it inline: `> [!WARNING] Unverified: <what and why>`.
2. **`(verify)` means look it up.** Those items change often (service names, retirements, limits, dates). Never write them from memory.
3. **Paths are fixed.** Create files exactly at the paths in your brief. Don't add, rename or move files. If the outline is wrong or missing something, say so in your package report.
4. **Stay inside your package.** Create and edit only the files your brief lists. You can link to any file in `OUTLINE.md`, including files nobody has written yet.
5. **Link, don't duplicate.** When another file owns a topic, link to it with a relative path and at most one sentence of summary, even if it doesn't exist yet.
6. **No real data.** No client names, account IDs, hostnames, IP addresses, keys or tenant IDs. Use the placeholders below.
7. **Safe by default.** Destructive steps get a pre-check, a dry-run or `-WhatIf` path, and a rollback. Scripts are read-only unless the caller passes an explicit flag to change something.
8. **Paraphrase vendor documentation.** Explain in your own words and link the source; don't paste documentation text.

## Workflow for each file

1. Read its spec in your brief (purpose, type and must-cover items) and skim the neighboring files in `OUTLINE.md` you'll link to.
2. Write it using the section skeleton for its type (below). Keep the headings, in order.
3. Validate it (table below). Code that hasn't passed its validator isn't done.
4. Complete the front matter or code header: `status: draft`, `owner`, `applies_to`, `sources`, and `last_verified` (today's date only for claims you actually checked today).

Working without a repo or shell, for example in a chat? Produce the same files at the same paths as downloads, and list every validator you couldn't run in your package report.

## Front matter (every Markdown file)

```yaml
---
title: "DNS record types"
type: reference          # see Document types
status: draft            # draft | reviewed | verified
summary: "One sentence."
tags: [networking, dns]
applies_to: []           # versions and platforms this was written or tested against
last_verified: never     # or YYYY-MM-DD
sources: []              # official documentation URLs
owner: W1-03             # work package ID
risk: low                # runbooks only: low | medium | high
---
```

## Code file headers

Scripts, queries and IaC files start with a comment block or docstring carrying the same metadata: purpose, `STATUS:`, `last_verified:`, `applies_to:`, `sources:` and usage. PowerShell uses comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.EXAMPLE`) and puts the metadata under `.NOTES`. JSON and CSV files can't hold comments, so document them in their folder README instead.

## Cookbook pages

`cookbook/` holds the basics: one page per topic, commands first, no theory. Its pages skip front matter and the type skeletons. Each recipe is a `###` task heading, a label line (kind, target, where), one code block, then an optional `Expect:` line and `>` notes. End each page with a status line that says how its commands were checked. After editing, run `python3 cookbook/build-html.py`.

## Document types

Use the section headings for your file's type, in this order. The text after each heading says what goes there; don't copy it into the file.

### guide

- **Overview**: What it is and when it matters, 2-4 sentences.
- **How it works**: The mechanism: explain why it behaves as it does, not just what to click.
- **Key decisions and trade-offs**: Options and when to pick each. Use a table for 3+ options.
- **Common tasks**: Short how-tos with exact commands (CLI/bash/PowerShell) and expected output.
- **Gotchas and limits**: Defaults that bite, quotas, failure modes. Cite a source for every number.
- **Security and cost notes**: Only what is specific to this topic. Write N/A if nothing.
- **Related**: Relative links to sibling guides, runbooks and templates.

### reference

- **Quick reference**: Tables or grouped command blocks, organized by task, not alphabetically.
- **Examples**: Realistic, copy-pasteable, using placeholder conventions from CLAUDE.md.
- **Gotchas**: Flags or behaviors that commonly surprise people.
- **Related**: Relative links.

### runbook

- **When to use**: Trigger condition or ticket type that starts this runbook.
- **Risk and impact**: Risk level, blast radius, expected downtime, whether it is reversible.
- **Prerequisites**: Access/roles, tools and versions, approvals, maintenance window.
- **Checklist**: One `- [ ]` box per phase.
- **Setup**: Variables to edit, then the wrong-target guard (`want` in Bash, `Want-Target` in PowerShell) as the first command block.
- **Pre-checks**: Read-only commands that confirm the current state. Take backups or snapshots here.
- **Procedure**: Phases as `### Phase N: Name`. Each change is followed by a check and its rollback.
- **Verification**: How to prove the whole job worked, with commands and expected results.
- **Rollback**: How to undo everything, and the point of no return if one exists.
- **Escalation**: When to stop and who or what to escalate to.
- **Post-actions**: Tickets, documentation, monitoring to restore, follow-ups.
- **Related**: Relative links.

Runbooks use command cards. Put one label line above every fenced block, in the order kind, target, where:

`**Change** · <ACCOUNT_NAME> · CloudShell us-east-1`

| Kind | Use |
|---|---|
| Setup | Variables, helpers, the guard. Changes nothing |
| Read-only check | Safe to run any time |
| Change | Creates, modifies, deletes, starts or stops something |
| Test | Expected to fail, or creates and deletes a throwaway |
| Rollback | Undoes the matching change |

Every change and rollback on a remote target is wrapped in the guard (`want "$TARGET" && { ...; }`). Every check is followed by an `Expect` line with the exact result. Values the reader must supply go on the block's first lines as variables marked `# EDIT`, never as placeholders inside a command.

### troubleshooting

- **Symptoms**: Exact error messages, codes, metrics and log lines people will search for.
- **Likely causes**: Ranked from most to least common.
- **Diagnostic flow**: Ordered checks with commands. A decision tree is fine.
- **Fixes by cause**: One subsection per cause, each linking to a runbook if one exists.
- **Prevention**: Guardrails, alarms or defaults that stop recurrence.
- **Related**: Relative links.

### checklist

- **When to use**: The moment in a process this checklist belongs to.
- **Checklist**: - [ ] items, grouped, each verifiable (say how to check it).
- **Sign-off**: Who signs off and what evidence is kept.
- **Related**: Relative links.

### triage

- **Symptom**: What the person sees or was told.
- **First five minutes**: Safe, read-only actions and what to capture before changing anything.
- **Decision tree**: Branching questions that route to domain runbooks and troubleshooting guides.
- **Escalate when**: Conditions that make this an incident or a security event.
- **Related runbooks**: Relative links into the domain folders.

### adr

- **Status**: proposed | accepted | superseded by ADR-xxxx.
- **Context**: Forces at play, constraints.
- **Decision**: What was decided, in one paragraph.
- **Consequences**: Good, bad and neutral results.
- **Alternatives considered**: Each with the reason it lost.

### template

- **How to use this template**: When to use it, who fills it, where the result is stored.
- **Template**: The fill-in body, with <PLACEHOLDER> fields and short guidance comments.

### index

- **Purpose**: What this section covers and who it is for.
- **How this section is organized**: The logic of the folder layout and naming.
- **Scope boundaries**: What lives here vs. in other sections, with links.

### module-doc

- **Purpose**: What it builds and the design choices it makes for you.
- **Usage**: Minimal and full examples.
- **Inputs**: Table: name, type, default, description.
- **Outputs**: Table: name, description.
- **Security defaults**: What is locked down by default and how to loosen it.
- **Testing**: How it was validated (lint, test, deploy in a sandbox).
- **Related**: Relative links.

## Folder READMEs

Every folder gets a `README.md` with `type: index` (or `module-doc` for a Terraform module, Lambda function or Ansible role folder). Use that type's skeleton above, then add a **Contents** table listing every file and subfolder in the folder with a one-line description. Section notes from the outline belong in Purpose or Scope boundaries.

## Validation

| Files | Validate with |
|---|---|
| `*.sh` | `shellcheck`; run with `--help` and `--dry-run` where supported |
| `*.ps1`, `*.psm1` | `Invoke-ScriptAnalyzer`; run with `-WhatIf`, on both 5.1 and 7 when the script targets both |
| `*.py` | `ruff check` and `python -m py_compile` |
| AWS IAM policy JSON | `aws accessanalyzer validate-policy` with the right `--policy-type` (trust policies: `RESOURCE_POLICY` plus `--validate-policy-resource-type AWS::IAM::AssumeRolePolicyDocument`) |
| Other JSON | `python -m json.tool` |
| `*.tf` | `terraform fmt -check`, `terraform validate`, `tflint` |
| CloudFormation `*.yaml` | `cfn-lint` |
| `*.bicep` | `az bicep build` |
| Kubernetes manifests | `kubeconform` or `kubectl apply --dry-run=client` |
| Other YAML | `yamllint` |
| `*.kql`, `*.sql` | Run against a sandbox (Resource Graph Explorer, Log Analytics, a test database) |
| `*.md` | Front matter complete; relative links point at paths in `OUTLINE.md`; command examples actually run |

## Status lifecycle

| Status | Meaning | Set by |
|---|---|---|
| `draft` | Written and self-validated | authoring agent |
| `reviewed` | A different agent checked it against the brief and its sources | reviewer |
| `verified` | Commands or code ran in a sandbox or passed a real validator, and `last_verified` is set | whoever ran it |

`reviewed` and `verified` require non-empty `sources` and a dated `last_verified`.

## Writing standards

- Lead with the mechanism: why something behaves the way it does, then how to operate it.
- Put every command in a fenced code block with a language tag; show expected output when it helps the reader confirm success.
- Show both Bash and PowerShell when a task is common to both worlds.
- Use tables to compare three or more options and prose for explanations. No filler introductions.
- One topic per file. If a file passes about 600 lines, propose a split in your report instead of splitting it yourself.
- Cite a source for every number (limits, quotas, timeouts). Link pricing pages instead of quoting prices.
- Runbooks must be followable at 3 a.m. by someone who didn't write them: exact commands, expected results, a rollback, and the point of no return if there is one.

## Placeholders

| Thing | Use |
|---|---|
| AWS account IDs | `111122223333`, plus `444455556666` for a second account |
| Azure tenant and subscription IDs | `00000000-0000-0000-0000-000000000000` |
| IPv4 | `192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24` (RFC 5737); private examples in `10.0.0.0/8` |
| IPv6 | `2001:db8::/32` (RFC 3849) |
| Domains | `example.com`, `example.net`, `corp.example.com` (RFC 2606) |
| Resource names | `<BUCKET_NAME>`, `<ROLE_NAME>`, `<RESOURCE_GROUP>` |
| Secrets | `<REDACTED>`, never a realistic-looking key |

## Naming

- kebab-case for folders and Markdown files (already fixed by the outline).
- Follow each ecosystem's conventions: PowerShell `Verb-Noun.ps1` with approved verbs (`Get-Verb`), Python `snake_case.py`, Ansible roles in `snake_case`, Terraform's standard file names.

## Git and hand-off

- Work on branch `wp/<package-id>`. If your session started on another branch (for example in an automatic worktree), create `wp/<package-id>` from it before your first commit. Commit per file or logical group using Conventional Commits, for example `docs(networking): add DNS troubleshooting guide`.
- Push the branch and open one PR per package with `gh pr create`, titled `<package-id>: <package name>`, with the package report as its description.
- A second agent reviews the PR against the brief and the review checklist in `plan/work-plan.md` before it's merged.

## Package report

End every package with:

- every file you created, with its status;
- anything left unverified, and why;
- outline problems you found (missing topics, wrong placement, overlaps);
- notes for other packages (topics they should cover or links they should add).
