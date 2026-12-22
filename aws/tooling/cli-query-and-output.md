---
title: "AWS CLI queries and output"
type: guide
status: draft
summary: "Filtering on the server and the client, JMESPath with real results, output formats, pagination and jq."
tags: [aws, cli, jmespath, jq]
applies_to: ["AWS CLI v2", "jmespath 1.1.0 (expressions run locally)"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-filter.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-output.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html
owner: W1-06
---

# AWS CLI queries and output

## Overview

There are two places to filter: AWS can filter before it sends the data, or the CLI can filter after it arrives. Do the first where you can, because it's faster. Use the second to shape what's left. The query language is JMESPath, and a few of its rules explain most confusing results.

## How it works

```text
AWS API  --filters-->  pages of JSON  --CLI joins pages-->  --query  -->  --output
(server side)                          (client side)
```

- **`--filters`** (or `--filter`, or parameters such as `--prefix`) is part of the API. Each service defines its own names, and fewer records come back.
- **`--query`** is JMESPath, evaluated on your machine. The CLI still downloads every page first, so it saves no time, API calls or throttling.

`--query` runs on the API's field names, such as `Reservations[].Instances[]`. To see the structure, run the command once with no query.

## Key decisions and trade-offs

| Tool | Good for | Limits |
|---|---|---|
| `--filters` | Reducing the result set | Fixed fields, simple matching |
| `--query` | Picking fields, simple conditions, no extra tools | No regular expressions, no arithmetic, no grouping |
| `jq` | Grouping, joins, math, CSV | Another program to install |

| Output | Use for |
|---|---|
| `json` | Feeding `jq` or another program. The default |
| `text` | Tab-separated values for shell loops |
| `table` | People |
| `yaml` | Reading long nested output |
| `yaml-stream` | Large results, printed as they arrive |
| `off` | Commands where only the exit code matters |

Set it with `--output`, `AWS_DEFAULT_OUTPUT`, or `output` in the profile.

## Common tasks

The results below come from this sample, which has the shape of `describe-instances` plus a `Volumes` list:

```json
{
  "Reservations": [
    { "Instances": [
      { "InstanceId": "i-0aaa1111bbbb22221", "InstanceType": "t3.micro",
        "State": { "Name": "running" }, "LaunchTime": "2026-11-02T09:00:00+00:00",
        "Tags": [ { "Key": "Env", "Value": "prod" }, { "Key": "Name", "Value": "web-1" } ] } ] },
    { "Instances": [
      { "InstanceId": "i-0aaa1111bbbb22222", "InstanceType": "t3.large",
        "State": { "Name": "stopped" }, "LaunchTime": "2026-10-12T09:00:00+00:00",
        "Tags": [ { "Key": "Name", "Value": "batch-1" } ] },
      { "InstanceId": "i-0aaa1111bbbb22223", "InstanceType": "m7g.large",
        "State": { "Name": "running" }, "LaunchTime": "2026-12-01T09:00:00+00:00" } ] } ],
  "Volumes": [ { "VolumeId": "vol-1", "Size": 100 }, { "VolumeId": "vol-2", "Size": 8 } ]
}
```

### Projections: `[]` flattens and `[*]` doesn't

```text
Reservations[].Instances[].InstanceId
["i-0aaa1111bbbb22221", "i-0aaa1111bbbb22222", "i-0aaa1111bbbb22223"]

Reservations[*].Instances[*].InstanceId
[["i-0aaa1111bbbb22221"], ["i-0aaa1111bbbb22222", "i-0aaa1111bbbb22223"]]
```

### Filters, and why you need the pipe

```text
Reservations[].Instances[?State.Name=='running'].InstanceId
[["i-0aaa1111bbbb22221"], ["i-0aaa1111bbbb22223"]]

Reservations[].Instances[] | [?State.Name=='running'].InstanceId
["i-0aaa1111bbbb22221", "i-0aaa1111bbbb22223"]
```

The first filters inside each reservation and keeps the nesting. The pipe ends the projection, so the filter sees one flat list. The same rule applies to an index: `[0]` before a pipe means "first of each", and `| [0]` means "first overall".

```text
Volumes[?Size>`50`].VolumeId
["vol-1"]

Reservations[].Instances[] | [?starts_with(InstanceType,'t3.')].InstanceId
["i-0aaa1111bbbb22221", "i-0aaa1111bbbb22222"]

Reservations[].Instances[] | [?LaunchTime<'2026-11-01'].InstanceId
["i-0aaa1111bbbb22222"]
```

Numbers go in backticks and strings in single quotes.

### Tags

```text
Reservations[].Instances[] | [?Tags[?Key=='Env' && Value=='prod']].InstanceId
["i-0aaa1111bbbb22221"]

Reservations[].Instances[] | [?!Tags].InstanceId
["i-0aaa1111bbbb22223"]
```

The second finds untagged instances. To print a tag as a column:

```bash
aws ec2 describe-instances --output table --query \
  'Reservations[].Instances[].{Id:InstanceId,Type:InstanceType,Name:Tags[?Key==`Name`]|[0].Value}'
```

Inside the braces, the pipe applies to one instance's tags, so `[0]` is safe. Instances with no `Name` tag show `None`.

### Functions

```text
sum(Volumes[].Size)
108

max_by(Volumes,&Size).VolumeId
"vol-1"

sort_by(Reservations[].Instances[], &LaunchTime)[-1].InstanceId
"i-0aaa1111bbbb22223"

join(',', Reservations[].Instances[].InstanceId)
"i-0aaa1111bbbb22221,i-0aaa1111bbbb22222,i-0aaa1111bbbb22223"
```

`&` passes an expression to a function instead of its result.

### Loop over results in a script

```bash
export AWS_PAGER=""
aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType]' --output text |
  while IFS=$'\t' read -r id type; do
    printf '%s is a %s\n' "$id" "$type"
  done
```

Use `[a,b]` for `text`, because the columns keep your order. `{A:a,B:b}` is sorted by key.

### Control pagination

| Flag | Effect |
|---|---|
| none | The CLI fetches every page |
| `--page-size 100` | Smaller requests, same total. Helps with timeouts and throttling |
| `--max-items 50` | Stops after 50 items and prints a `NextToken` |
| `--starting-token <TOKEN>` | Continues from that token |
| `--no-paginate` | One API call only, so results can be incomplete |

### Hand off to jq

Count by state, and list names with a fallback. These ran against the sample:

```bash
aws ec2 describe-instances --output json |
  jq -r '[.Reservations[].Instances[]] | group_by(.State.Name)[] | [.[0].State.Name, length] | @tsv'
```

```text
running	2
stopped	1
```

```bash
aws ec2 describe-instances --output json |
  jq -r '.Reservations[].Instances[] | [.InstanceId, ((.Tags//[]) | from_entries | .Name // "-")] | @tsv'
```

```text
i-0aaa1111bbbb22221	web-1
i-0aaa1111bbbb22222	batch-1
i-0aaa1111bbbb22223	-
```

More in [jq-cookbook.md](../../scripting/data-formats/jq-cookbook.md).

> [!WARNING]
> Unverified: the JMESPath and `jq` expressions ran locally against the sample. The full `aws` commands, the output formats and the pagination flags weren't run, because no account was available.

## Gotchas and limits

- **With `--output text`, `--query` runs once per page.** `length(...)`, `[0]` and `sort_by` then give one answer for each page. With `json` or `yaml` the pages are joined first. For counts, use `--output json`.
- **Bash runs backticks inside double quotes.** Put the query in single quotes, or use `'...'` strings inside a double-quoted query. In PowerShell, use single quotes outside.
- **A misspelled field returns `null`, not an error.** Field names are case-sensitive.
- **Comparing a number with a string is an error.** ``Size>'50'`` raised `TypeError` in the jmespath library. Use backticks.
- **Empty text output is the word `None`** when the query result is null. Test for it in scripts: `[[ $id == None ]]`.
- **The pager** waits for a key in scripts. Set `AWS_PAGER=""` or use `--no-cli-pager`.

## Security and cost notes

`--query` doesn't hide data from logs that record the full response, such as `--debug` output. Avoid `--debug` on calls that return secrets.

## Related

- [cli-cookbook.md](cli-cookbook.md)
- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [jq cookbook](../../scripting/data-formats/jq-cookbook.md)
