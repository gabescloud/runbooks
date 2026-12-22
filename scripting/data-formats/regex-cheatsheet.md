---
title: "Regex cheat sheet"
type: reference
status: draft
summary: "How regex syntax differs between POSIX ERE, PCRE and .NET, with tested patterns for IPs, ARNs and timestamps."
tags: [scripting, regex]
applies_to: ["GNU grep 3.11", "Bash 5.2", ".NET (from documentation)"]
last_verified: 2026-12-22
sources:
  - https://www.gnu.org/software/grep/manual/grep.html
  - https://learn.microsoft.com/en-us/dotnet/standard/base-types/character-classes-in-regular-expressions
  - https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_comparison_operators
owner: W1-01
---

# Regex cheat sheet

## Quick reference

**Which flavor does each tool use?**

| Tool | Flavor |
|---|---|
| `grep`, `sed` | POSIX basic (BRE): `+ ? \| ( ) { }` are literal unless escaped (a GNU extension) |
| `grep -E`, `sed -E`, `awk`, Bash `=~` | POSIX extended (ERE) |
| `grep -P` | PCRE (GNU grep only) |
| `jq` | Oniguruma, close to PCRE |
| Python `re` | Python's own, close to PCRE |
| PowerShell `-match`, `-replace`, `Select-String` | .NET |

**What works where**

| Feature | ERE | PCRE | .NET |
|---|---|---|---|
| Digit | `[0-9]` | `\d` | `[0-9]`; `\d` also matches non-Latin digits |
| Whitespace | `[[:space:]]` | `\s` | `\s` |
| Word character | `[[:alnum:]_]` | `\w` | `\w` (Unicode) |
| Lazy match | No | `.*?` | `.*?` |
| Lookahead, lookbehind | No | `(?=x)` `(?!x)` `(?<=x)` | `(?=x)` `(?!x)` `(?<=x)` |
| Named group | No | `(?<name>x)` | `(?<name>x)` |
| Group in a replacement | `\1` | Depends on the tool | `$1` or `${name}` |
| Case-insensitive | `grep -i` | `(?i)` | Default for `-match`; use `-cmatch` for case-sensitive |

## Examples

These patterns were tested in ERE with `grep -E` and use no flavor-specific syntax.

**IPv4 address**, each octet limited to 0-255:

```bash
ip='((25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])\.){3}(25[0-5]|2[0-4][0-9]|1[0-9][0-9]|[1-9]?[0-9])'
grep -qxE "$ip" <<< '192.0.2.255' && echo match
grep -qxE "$ip" <<< '256.1.1.1' || echo 'no match'
```

```text
match
no match
```

`-x` requires the whole line to match. Without it, the pattern finds `56.1.1.1` inside `256.1.1.1`.

**AWS ARN**, in any partition. Region and account can be empty, and AWS managed policies have `aws` as the account:

```bash
arn='arn:aws[a-z-]*:[a-z0-9-]+:[a-z0-9-]*:([0-9]{12}|aws)?:[^[:space:]"]+'
```

| Input | Result |
|---|---|
| `arn:aws:s3:::my-bucket/key` | match |
| `arn:aws:iam::111122223333:role/app` | match |
| `arn:aws:iam::aws:policy/ReadOnlyAccess` | match |
| `arn:aws-us-gov:ec2:us-gov-west-1:111122223333:instance/i-0aaa` | match |
| `arn:foo` | no match |

**ISO 8601 timestamp**, with a required time zone:

```bash
ts='[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:?[0-9]{2})'
```

It matches `2026-01-31T12:00:00Z` and `2026-01-31T12:00:00.123+05:30`. It checks the shape, not the calendar, so month 13 passes.

**Capture groups in Bash**

```bash
if [[ "i-0abc12" =~ ^i-([0-9a-f]+)$ ]]; then echo "${BASH_REMATCH[1]}"; fi
```

```text
0abc12
```

**Capture groups in PowerShell**

```powershell
if ('i-0abc12' -match '^i-(?<id>[0-9a-f]+)$') { $Matches.id }
'web-01' -replace '([a-z]+)-([0-9]+)', '$2:$1'
```

> [!WARNING]
> Unverified: the PowerShell examples come from documentation and were not run. PowerShell was not available where this page was tested.

**Print only the part after a prefix** (`grep -P`; `\K` drops everything matched so far)

```bash
grep -oP 'user=\K\w+' <<< 'user=alice id=42'
```

```text
alice
```

## Gotchas

- **`\d` in ERE is not an error, it's wrong.** With GNU grep 3.11, `echo a1 | grep -E '\d'` finds nothing, because `\d` matches the letter `d`. Use `[0-9]`.
- **ERE has no lazy quantifier.** On `<a><b>`, `grep -oE '<.*>'` returns the whole string. Use `<[^>]*>`, which works in every flavor.
- **Don't quote the pattern in Bash `=~`.** Quoted text is matched literally. Keep complex patterns in a variable: `[[ $s =~ $re ]]`.
- **Single-quote .NET replacements.** In double quotes, PowerShell expands `$1` as a variable before `-replace` sees it.
- **`$Matches` keeps its old value** when a match fails, and isn't set when the left side is a collection. Read it only inside the `if`.
- **Escape the dots.** `10.0.0.1` as a pattern also matches `10x0y0z1`.
- **Use a parser for structured data.** [jq](jq-cookbook.md) and [yq](yq-cookbook.md) are safer than regex on JSON and YAML.

## Related

- [jq cookbook](jq-cookbook.md) and [yq cookbook](yq-cookbook.md)
- [Text processing cheat sheet](../../linux/fundamentals/text-processing-cheatsheet.md)
- [Bash standards](../bash/standards.md)
