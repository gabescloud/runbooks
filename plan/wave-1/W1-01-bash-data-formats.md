# W1-01: Bash & data formats

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-01 exactly as specified in plan/wave-1/W1-01-bash-data-formats.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-01 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 8 files and 4 folder READMEs |
| Linked by | Every `.sh` file in the repo, and every CLI reference or cookbook that pipes command output. |

## Mission

Set the Bash standard every shell script in the repo follows, ship the starter template and two sourceable libraries, and write the jq, yq and regex references that CLI-heavy docs link to instead of re-explaining.

## Boundaries

PowerShell and Python standards are W1-02. Task scripts live with their domain (for example `linux/scripts/`), not here. You own `scripting/README.md`, so its Contents table covers all four subfolders, including W1-02's.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### scripting/bash/

#### `scripting/bash/standards.md` (guide)

Strict mode and its caveats ; quoting ; [[ ]] ; getopts ; trap cleanup ; log to stderr ; exit codes ; shellcheck-clean ; when to switch to Python.

#### `scripting/bash/pitfalls.md` (guide)

Word splitting ; globbing ; pipefail with grep -q ; subshell scope ; local masking exit codes ; set -e surprises.

#### `scripting/bash/script-template.sh` (Bash script)

Starter with strict mode, usage, getopts, logging, trap and --dry-run.

### scripting/bash/lib/

#### `scripting/bash/lib/logging.sh` (Bash script)

Sourceable leveled, timestamped log functions.

#### `scripting/bash/lib/retry.sh` (Bash script)

Retry with exponential backoff and jitter.

### scripting/data-formats/

#### `scripting/data-formats/jq-cookbook.md` (reference)

select, map, to_entries, @csv/@tsv, --arg, applied to AWS/Azure CLI output.

#### `scripting/data-formats/yq-cookbook.md` (reference)

In-place YAML and Kubernetes manifest edits.

#### `scripting/data-formats/regex-cheatsheet.md` (reference)

POSIX ERE vs PCRE vs .NET ; patterns for IPs, ARNs, timestamps.

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `scripting/README.md`: Language standards and reusable building blocks. Task scripts live with their domain.
- `scripting/bash/README.md`
- `scripting/bash/lib/README.md`
- `scripting/data-formats/README.md`

## Accuracy traps

1. `set -e` is not a safety net. It's ignored inside `if` and `while` conditions, in `&&`/`||` chains (except the last command), after `!`, and inside any function called from those contexts; `local var=$(cmd)` also hides the command's exit code. Show the safe patterns, don't just recommend strict mode.
2. With `pipefail`, `grep -q` or `head` can make a pipeline fail with status 141 (SIGPIPE) even though the match succeeded, because the reader exits early. Explain it and show the fix.
3. Two unrelated tools are called `yq`: mikefarah's Go binary and the Python wrapper around jq, with incompatible syntax. Pick one, state the version, and show how to tell which one is installed.
4. macOS ships BSD tools: `sed -i` needs a suffix argument (`sed -i ''`), `grep -P` doesn't exist, and `date` and `stat` flags differ. Repo scripts target GNU/Linux; document the macOS differences once, here.
5. Say which regex flavor each tool uses (`grep -E` is POSIX ERE, `grep -P` is PCRE, PowerShell's `-match` is .NET) and where the same pattern behaves differently.
6. `retry.sh` needs exponential backoff with jitter, a maximum attempt count, and a way for callers to mark errors as not worth retrying.

## Validation

- `shellcheck` on every `.sh` file, with no disabled checks unless a comment justifies it.
- Run `script-template.sh --help` and `--dry-run`, and source both libraries from a throwaway test script.
- Run every jq and yq example against sample JSON or YAML shown in the doc.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-01`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-01: Bash & data formats` is open with the package report as its description.
