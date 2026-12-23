---
title: "Bash pitfalls"
type: guide
status: draft
summary: "The Bash behaviors that break scripts silently, each with a demonstration and a safe pattern."
tags: [scripting, bash, troubleshooting]
applies_to: ["Bash 4.2+ (output captured on 5.2)"]
last_verified: 2026-12-22
sources:
  - https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html
  - https://www.gnu.org/software/bash/manual/html_node/The-Shopt-Builtin.html
  - https://www.gnu.org/software/bash/manual/bash.html
owner: W1-01
---

# Bash pitfalls

## Overview

Each pitfall below fails quietly: the script keeps going, or stops without a message. Every example was run on Bash 5.2 and shows its real output. For the rules that avoid them, see [standards.md](standards.md).

## How it works

Three mechanisms cause nearly all of these:

1. **Expansion happens before execution.** Bash substitutes variables, splits the result on whitespace, and expands wildcards, all before it runs the command. Quotes turn off the last two steps.
2. **Some constructs run in a subshell**, a copy of the shell. Pipelines, `( )` and `$( )` get copies of your variables, and changes to a copy are lost.
3. **`set -e` has exceptions**, and they apply to everything called from an exempt context, however deep.

## Key decisions and trade-offs

| Situation | Safe pattern | Cost |
|---|---|---|
| A command may fail and that's fine | `cmd \|\| true`, with a comment saying why | Hides every failure, not only the expected one |
| You need the exit code | `rc=0; cmd \|\| rc=$?` | None |
| A pipeline's reader exits early | Let the reader consume everything, or use `< <(cmd)` | Reads all input, or loses the writer's exit code |
| A loop must change variables | `while ...; done < <(cmd)` | Loses `cmd`'s exit code; write to a file first if it matters |

## Common tasks

### `set -e` is ignored inside a function used as a condition

```bash
set -e
f() { false; echo "still running"; }
if f; then echo "f succeeded"; fi
```

```text
still running
f succeeded
```

`false` failed, yet `f` ran on and returned the status of its last `echo`. The same happens with `f && ...`, `f || ...` and `! f`. In functions that might be used this way, check explicitly: `false || return 1`.

### `local` and `export` hide a command's exit code

```bash
set -e
f() { local v=$(false); echo "rc hidden: $?"; }
f
```

```text
rc hidden: 0
```

`$?` is the status of `local`, which succeeded. Declare first, then assign:

```bash
local v
v=$(some_command)
```

### `pipefail` turns a successful match into a failure

```bash
set -o pipefail
seq 1 100000 | grep -q 5
echo "$? (${PIPESTATUS[*]})"
```

```text
141 (141 0)
```

`grep -q` exits at the first match. `seq` is still writing, so the kernel kills it with SIGPIPE, and 128 + 13 = 141. The match succeeded and the pipeline reports failure. It depends on timing and input size, so it can pass in testing and fail in production. `head` does the same. Either let `grep` read everything, or take the writer out of the pipeline:

```bash
seq 1 100000 | grep 5 > /dev/null
grep -q 5 < <(seq 1 100000)
```

### Variables set in a piped loop disappear

```bash
n=0
printf 'a\nb\n' | while read -r _; do n=$((n+1)); done
echo "$n"
```

```text
0
```

The loop ran in a subshell. Redirect instead, and it prints 2:

```bash
while read -r _; do n=$((n+1)); done < <(printf 'a\nb\n')
```

### Unquoted variables split

```bash
f="my file.txt"
printf '<%s>' $f; echo
printf '<%s>' "$f"; echo
```

```text
<my><file.txt>
<my file.txt>
```

### A glob that matches nothing stays literal

In a directory with no `.log` files:

```bash
for f in *.log; do echo "$f"; done
```

```text
*.log
```

Run `shopt -s nullglob` first and the loop doesn't run at all. Leave it off elsewhere: with `nullglob`, `ls *.log` becomes a bare `ls` and lists everything.

### `((n++))` can end the script

```bash
set -e
n=0
((n++))
echo "never printed"
```

`(( ))` returns 1 when its result is 0, and `n++` evaluates to the old value, 0. Use `n=$((n+1))`.

### Leading zeros mean octal

```bash
x=08
echo $((x+1))      # error: value too great for base
echo $((10#$x+1))  # 9
```

This one waits for August or September, when `date +%m` returns `08` or `09`.

## Gotchas and limits

- A failure inside `<(cmd)` is never reported, even in strict mode: `cat <(false)` succeeds.
- `x=$(false; echo hi)` succeeds under `set -e`, because command substitution turns `-e` off. `shopt -s inherit_errexit` (Bash 4.4+) keeps it on.
- Don't loop over `ls` or an unquoted `$(find ...)`. Use a glob, or `find ... -print0` with `while IFS= read -r -d '' f`.
- `echo "$v"` treats a value such as `-n` as an option. Use `printf '%s\n' "$v"`.
- `cd "$dir"` can fail and leave later commands running in the wrong place. Write `cd "$dir" || exit 1`, even in strict mode.

## Security and cost notes

An empty variable in a delete is the classic disaster: `rm -rf "$dir/"*` becomes `rm -rf /*`. `set -u` catches an unset variable but not an empty one, so use `"${dir:?}"`, which stops on both.

## Related

- [standards.md](standards.md)
- [script-template.sh](script-template.sh)
- [ShellCheck](https://www.shellcheck.net/) catches most of these before you run the script
