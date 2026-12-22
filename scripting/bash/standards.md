---
title: "Bash standards"
type: guide
status: draft
summary: "The rules every Bash script in this repo follows, and why each one exists."
tags: [scripting, bash]
applies_to: ["Bash 4.2+", "GNU/Linux"]
last_verified: 2026-12-22
sources:
  - https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html
  - https://www.gnu.org/software/bash/manual/html_node/The-Shopt-Builtin.html
  - https://www.gnu.org/software/bash/manual/bash.html
  - https://man.freebsd.org/cgi/man.cgi?query=sed&sektion=1&manpath=macOS+14.8
owner: W1-01
---

# Bash standards

## Overview

These are the rules for every `.sh` file in this repo. Most of them exist because Bash's default reaction to a mistake is to carry on. Start new scripts from [script-template.sh](script-template.sh), which already follows them.

## How it works

Bash runs each line whether or not the last one worked, treats an unset variable as an empty string, and reports only the last command's status from a pipeline. Strict mode changes those three defaults:

```bash
set -Eeuo pipefail
```

| Option | Effect |
|---|---|
| `-e` | Exit when a command fails, with large exceptions (below) |
| `-u` | Treat an unset variable as an error |
| `-o pipefail` | A pipeline fails if any command in it fails |
| `-E` | Functions and subshells inherit the `ERR` trap |

`-e` is a backstop, not error handling. Bash ignores it in the condition of `if`, `while` and `until`, in every part of an `&&` or `||` list except the last, after `!`, and **inside any function called from one of those places**. Check the commands that matter explicitly:

```bash
if ! aws s3 cp "$file" "s3://$bucket/"; then
  die "upload failed: $file"
fi
```

[pitfalls.md](pitfalls.md) demonstrates each exception.

## Key decisions and trade-offs

**When to switch to Python.** Bash is good at running programs and connecting them. Move to [Python](../python/standards.md) when any of these is true:

| Signal | Why Bash struggles |
|---|---|
| Nested data, or more than a couple of `jq` calls | Bash has no nested data structures |
| Retries, paging or concurrency against an API | The cloud SDKs already provide these |
| Logic you'd want unit tests for | Testing Bash functions is awkward |
| More than about 200 lines (a rule of thumb) | Global variables make long scripts hard to follow |

**`[[ ]]`, not `[ ]`.** `[[ ]]` is shell syntax, so it doesn't split unquoted variables or expand globs, and it adds `=~` and pattern matching. Use `(( ))` for numbers: inside `[[ ]]`, `<` compares strings, so `[[ 10 < 9 ]]` is true.

**`getopts`, not `getopt`.** `getopts` is built into Bash and behaves the same everywhere. It handles short options only, so the template translates long options first. The external `getopt` differs between Linux and macOS.

## Common tasks

**Start a new script.** Copy the template and its logging library together:

```bash
mkdir -p mytool/lib
cp scripting/bash/script-template.sh mytool/mytool.sh
cp scripting/bash/lib/logging.sh mytool/lib/
```

**Quote every expansion.** Use `"$var"`, `"$(command)"` and `"${array[@]}"`. Build commands in arrays, never in strings:

```bash
args=(--recursive --exclude '*.tmp')
if [[ "$DRY_RUN" == true ]]; then args+=(--dryrun); fi
aws s3 cp "$src" "$dest" "${args[@]}"
```

**Clean up with a trap.** An `EXIT` trap runs on success, on failure and on `exit`, so temporary files don't pile up. Save the exit code first, because the cleanup commands overwrite `$?`:

```bash
cleanup() {
  local rc=$?
  rm -rf -- "$work_dir"
  exit "$rc"
}
work_dir=$(mktemp -d)
trap cleanup EXIT
```

**Keep stdout for data.** Send messages to stderr so the script still works in a pipeline. [lib/logging.sh](lib/logging.sh) does this for you.

**Use meaningful exit codes.** 0 is success and 1 is a general failure. This repo uses 64 for bad usage, a convention from BSD's `sysexits.h`. Bash itself uses 126 (found but not executable), 127 (not found) and 128+N (killed by signal N).

**Lint before committing.** Scripts must pass with no findings. If you have to disable a check, put the reason in a comment on the line above the directive.

```bash
shellcheck -x -P SCRIPTDIR scripting/bash/script-template.sh
```

`-x` follows `source` lines and `-P SCRIPTDIR` looks for sourced files next to the script.

## Gotchas and limits

**macOS is not GNU/Linux.** Repo scripts target GNU/Linux. macOS ships Bash 3.2 and BSD tools, which breaks things in quiet ways:

| Task | GNU/Linux | macOS |
|---|---|---|
| Edit in place, no backup | `sed -i 's/a/b/' f` | `sed -i '' 's/a/b/' f` |
| Perl-style regex | `grep -P` | Not available; use `perl -ne` |
| Yesterday | `date -d yesterday +%F` | `date -v-1d +%F` |
| File size | `stat -c %s f` | `stat -f %z f` |
| Lowercase a variable | `${v,,}` (Bash 4+) | `tr '[:upper:]' '[:lower:]'` |

> [!WARNING]
> Unverified: the macOS column was not run on a Mac. Only the `sed -i ''` form was checked against its manual page.

To run repo scripts on a Mac, use a Linux container, or install `bash`, `coreutils`, `gnu-sed` and `grep` with Homebrew.

**`-e` doesn't reach into `$( )`.** Command substitution turns `-e` off unless you run `shopt -s inherit_errexit` (Bash 4.4+).

**An `ERR` trap is not a stack trace.** It reports the failing line, but it's skipped in the same contexts where `-e` is ignored.

## Security and cost notes

- Never `eval` input or build a command from a string: that's how a filename becomes a command.
- Put `--` before paths you don't control (`rm -- "$f"`), so a file named `-rf` isn't read as an option.
- Create temporary files with `mktemp`. Predictable names in `/tmp` can be hijacked by other local users.
- Don't pass secrets as arguments, because `ps` shows them to every user on the host. Use a file, stdin or an environment variable, and keep `set -x` off around them.

## Related

- [pitfalls.md](pitfalls.md): the failures these rules prevent
- [script-template.sh](script-template.sh), [lib/logging.sh](lib/logging.sh), [lib/retry.sh](lib/retry.sh)
- [PowerShell standards](../powershell/standards.md) and [Python standards](../python/standards.md)
- [jq cookbook](../data-formats/jq-cookbook.md)
