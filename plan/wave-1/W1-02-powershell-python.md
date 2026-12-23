# W1-02: PowerShell & Python

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-02 exactly as specified in plan/wave-1/W1-02-powershell-python.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-02 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 11 files and 2 folder READMEs |
| Linked by | Every `.ps1` and `.py` file in the repo. |

## Mission

Set the PowerShell and Python standards, templates and SDK patterns that every Windows, Azure and AWS automation script follows, including the multi-account runner later AWS scripts build on.

## Boundaries

Bash and data formats are W1-01. Setting up the AWS CLI and SDK is W1-06 (`aws/tooling/`); the Azure CLI and PowerShell setup is W1-07 (`azure/tooling/`). Keep this package about writing code, not configuring tools.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### scripting/powershell/

#### `scripting/powershell/standards.md` (guide)

Approved verbs ; advanced functions ; SupportsShouldProcess for -WhatIf ; comment-based help ; emit objects not text ; PSScriptAnalyzer-clean ; 5.1 vs 7 compatibility.

#### `scripting/powershell/error-handling.md` (guide)

Terminating vs non-terminating ; -ErrorAction Stop inside try ; $ErrorActionPreference ; finally.

#### `scripting/powershell/remoting.md` (guide)

WinRM vs SSH remoting ; Invoke-Command fan-out and -ThrottleLimit ; the double-hop problem ; JEA.

#### `scripting/powershell/modules-and-secrets.md` (guide)

Module layout ; PSResourceGet ; SecretManagement ; never plain-text credentials.

#### `scripting/powershell/pester.md` (guide)

Pester 5 structure ; mocking ; CI integration.

#### `scripting/powershell/Script-Template.ps1` (PowerShell script)

Advanced script template with CmdletBinding, ShouldProcess, help, logging, error handling.

### scripting/python/

#### `scripting/python/standards.md` (guide)

Layout ; venv/uv ; type hints ; logging ; argparse/typer ; ruff.

#### `scripting/python/boto3-patterns.md` (guide)

Paginators ; waiters ; retry config ; assume-role sessions ; multi-account and multi-region fan-out ; error codes.

#### `scripting/python/azure-sdk-patterns.md` (guide)

DefaultAzureCredential chain ; management vs data plane clients ; paging ; retries.

#### `scripting/python/cli_tool_template.py` (Python)

argparse, logging, exit codes and --dry-run skeleton.

#### `scripting/python/multi_account_runner.py` (Python)

Iterate org accounts, assume a role, run a function per account and region, collect results.

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `scripting/powershell/README.md`
- `scripting/python/README.md`

## Accuracy traps

1. Windows Server ships Windows PowerShell 5.1; PowerShell 7 is a separate install (verify for Server 2025). Server-side scripts must run on 5.1 unless they declare `#Requires -Version 7`. Cover the differences that break scripts: default file encoding (5.1's `Out-File` and `>` write UTF-16LE, 7 writes UTF-8 without BOM) and 7-only syntax such as `ForEach-Object -Parallel`, the ternary and null-coalescing operators.
2. `$ErrorActionPreference = 'Stop'` doesn't make a native executable's non-zero exit code throw. Check `$LASTEXITCODE`, or use the PowerShell 7.4+ preference variable for native commands (verify the name and version).
3. `-WhatIf` only works end to end when the script declares `SupportsShouldProcess` and wraps each change in `$PSCmdlet.ShouldProcess()`. The template must demonstrate it, with `ConfirmImpact`.
4. Scripts emit objects, not formatted text: no `Format-Table` or `Write-Host` in data paths.
5. Python minimum version: host scripts may meet a distro's system interpreter, which can be older than the oldest upstream-supported release (check Amazon Linux 2023's default `python3`). Choose the minimum deliberately and state it in `standards.md`.
6. boto3: always use paginators, configure retries through `botocore.config.Config` (standard or adaptive mode), create a session per thread (sessions aren't thread-safe; clients are), and in `multi_account_runner.py` handle opt-in regions (`describe_regions(AllRegions=True)` returns each region's opt-in status).
7. Azure SDK: `DefaultAzureCredential` is a convenience chain whose order has changed between releases (verify). Microsoft recommends a specific credential, such as managed identity, for production code; show both.

## Validation

- `Invoke-ScriptAnalyzer` with default rules on every `.ps1`; run the template with `-WhatIf` on Windows PowerShell 5.1 and PowerShell 7.
- `ruff check` and `python -m py_compile` on every `.py`; run `cli_tool_template.py --help`.
- Run `multi_account_runner.py` in a sandbox with a read-only role and record the IAM permissions it needs.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-02`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-02: PowerShell & Python` is open with the package report as its description.
