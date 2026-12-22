---
title: "jq cookbook"
type: reference
status: draft
summary: "jq patterns for turning AWS and Azure CLI JSON into lists, tables and CSV."
tags: [scripting, json, aws, azure]
applies_to: ["jq 1.7"]
last_verified: 2026-12-22
sources:
  - https://jqlang.org/manual/
owner: W1-01
---

# jq cookbook

The examples use two sample files. Save them to follow along; all output shown is real.

`instances.json`, the shape of `aws ec2 describe-instances`:

```json
{"Reservations":[
  {"Instances":[
    {"InstanceId":"i-0aaa","InstanceType":"t3.micro","State":{"Name":"running"},"PrivateIpAddress":"10.0.1.10",
     "Tags":[{"Key":"Name","Value":"web-1"},{"Key":"Environment","Value":"prod"}]},
    {"InstanceId":"i-0bbb","InstanceType":"m7g.large","State":{"Name":"stopped"},"PrivateIpAddress":"10.0.1.11"}]},
  {"Instances":[
    {"InstanceId":"i-0ccc","InstanceType":"t3.micro","State":{"Name":"running"},"PrivateIpAddress":"10.0.2.10",
     "Tags":[{"Key":"Name","Value":"db, primary"}]}]}]}
```

`vms.json`, the shape of `az vm list`:

```json
[{"name":"vm-app-1","resourceGroup":"rg-prod","location":"eastus","tags":{"env":"prod","owner":"platform"}},
 {"name":"vm-dev-1","resourceGroup":"rg-dev","location":"westeurope","tags":null}]
```

## Quick reference

| Task | Filter |
|---|---|
| Every element of an array | `.[]` |
| Keep some elements | `.[] \| select(.location == "eastus")` |
| Change every element of an array | `map(...)` |
| Default for null or missing | `.x // "default"` |
| Tag list to object | `(.Tags // []) \| from_entries` |
| Object to key/value pairs | `to_entries[]` |
| Regex test | `select(.name \| test("^vm-"))` |
| Group and count | `group_by(.type) \| map({type: .[0].type, count: length})` |
| Key with a dash or dot | `.tags["cost-center"]` |
| Merge separate JSON documents | `jq -s 'map(...)'` |

| Flag | Effect |
|---|---|
| `-r` | Print strings without quotes |
| `-c` | One line per result |
| `-n` | Don't read input; build JSON from scratch |
| `-s` | Read all inputs into one array |
| `-e` | Exit 1 if the last result is null or false |
| `--arg n v` | Pass a shell value in as a string |
| `--argjson n v` | Pass a value in as JSON (number, boolean, object) |

## Examples

**IDs of running instances**

```bash
jq -r '.Reservations[].Instances[] | select(.State.Name == "running") | .InstanceId' instances.json
```

```text
i-0aaa
i-0ccc
```

**A table with the Name tag.** `// []` covers instances with no tags at all, and `// "-"` covers a missing Name.

```bash
jq -r '.Reservations[].Instances[]
  | [.InstanceId, .InstanceType, ((.Tags // []) | from_entries | .Name // "-")]
  | @tsv' instances.json
```

```text
i-0aaa	t3.micro	web-1
i-0bbb	m7g.large	-
i-0ccc	t3.micro	db, primary
```

**CSV with a header.** `@csv` quotes values, so the comma in `db, primary` is safe.

```bash
jq -r '["id","type","name"],
  (.Reservations[].Instances[] | [.InstanceId, .InstanceType, ((.Tags // []) | from_entries | .Name // "")])
  | @csv' instances.json
```

```text
"id","type","name"
"i-0aaa","t3.micro","web-1"
"i-0bbb","m7g.large",""
"i-0ccc","t3.micro","db, primary"
```

**Count by type**

```bash
jq -c '[.Reservations[].Instances[]] | group_by(.InstanceType)
  | map({type: .[0].InstanceType, count: length})' instances.json
```

```text
[{"type":"m7g.large","count":1},{"type":"t3.micro","count":2}]
```

**Filter by a shell variable.** Pass values with `--arg`; never paste them into the filter string.

```bash
env=prod
jq -r --arg env "$env" '.Reservations[].Instances[]
  | select((.Tags // []) | from_entries | .Environment == $env) | .InstanceId' instances.json
```

```text
i-0aaa
```

**Resources missing a tag**

```bash
jq -r '.Reservations[].Instances[]
  | select((.Tags // []) | any(.Key == "Environment") | not) | .InstanceId' instances.json
```

```text
i-0bbb
i-0ccc
```

**Flatten Azure tags.** Azure returns tags as an object, not a list, so use `to_entries`.

```bash
jq -r '.[] | .name as $n | (.tags // {}) | to_entries[] | "\($n) \(.key)=\(.value)"' vms.json
```

```text
vm-app-1 env=prod
vm-app-1 owner=platform
```

**Build a lookup object**

```bash
jq -c 'map({(.name): .resourceGroup}) | add' vms.json
```

```text
{"vm-app-1":"rg-prod","vm-dev-1":"rg-dev"}
```

**Create JSON safely in a script**

```bash
jq -nc --arg name web-1 --argjson port 443 '{name: $name, port: $port}'
```

```text
{"name":"web-1","port":443}
```

## Gotchas

- **`--arg` always passes a string.** `jq -n --arg n 5 '$n == 5'` is `false`. Use `--argjson` for numbers.
- **Iterating over null is an error.** `.tags[]` on an untagged resource fails with `Cannot iterate over null` and exit code 5, after printing part of the output. Write `(.tags // {})[]`, or `.tags[]?` to skip it.
- **A dash is subtraction.** `.tags.cost-center` fails to compile. Write `.tags["cost-center"]`.
- **`-r` prints a missing value as the word `null`.** Add `// empty` to print nothing instead.
- **`//` also replaces `false`.** `.enabled // true` is always true. Use `if .enabled == null then true else .enabled end`.
- **Filter at the source first.** `--filters` in the AWS CLI reduces what the API returns; jq only sees what has already been downloaded. See the [AWS CLI query guide](../../aws/tooling/cli-query-and-output.md).

## Related

- [yq cookbook](yq-cookbook.md) for YAML
- [Regex cheat sheet](regex-cheatsheet.md): `test` and `capture` use Oniguruma, which is close to PCRE
- [AWS CLI cookbook](../../aws/tooling/cli-cookbook.md) and [Azure CLI](../../azure/tooling/az-cli.md)
