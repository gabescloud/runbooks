---
title: "AWS CLI cookbook"
type: reference
status: draft
summary: "Everyday AWS CLI commands that work across services: identity, Regions, tags, waiting and dry runs."
tags: [aws, cli, bash]
applies_to: ["AWS CLI v2", "Bash 4.2+"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_GetCallerIdentity.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-filter.html
  - https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html
  - https://docs.aws.amazon.com/resource-explorer/latest/userguide/getting-started.html
owner: W1-06
---

# AWS CLI cookbook

## Quick reference

Start scripts and long sessions with `export AWS_PAGER=""`. Otherwise CLI v2 opens a pager and waits for a key.

### Where am I?

```bash
aws sts get-caller-identity
aws sts get-caller-identity --query Account --output text
aws configure list
aws iam list-account-aliases --query 'AccountAliases[0]' --output text
```

### What exists?

| Need | Command |
|---|---|
| Resources with a tag, one Region | `aws resourcegroupstaggingapi get-resources --tag-filters Key=Env,Values=prod` |
| Search everything indexed | `aws resource-explorer-2 search --query-string 'service:ec2 tag:Env=prod'` |
| Regions enabled in this account | `aws ec2 describe-regions --query 'Regions[].RegionName' --output text` |
| Every Region, with its opt-in status | `aws ec2 describe-regions --all-regions --query 'Regions[].[RegionName,OptInStatus]' --output text` |

### Is it ready?

```bash
aws ec2 wait instance-running --instance-ids <INSTANCE_ID>
aws ec2 wait instance-status-ok --instance-ids <INSTANCE_ID>
aws rds wait db-instance-available --db-instance-identifier <DB_NAME>
aws cloudformation wait stack-create-complete --stack-name <STACK_NAME>
aws ecs wait services-stable --cluster <CLUSTER> --services <SERVICE>
```

`aws <service> wait help` lists the waiters for a service.

### Would it work?

| Service | Preview |
|---|---|
| EC2 | `--dry-run` on most calls. Checks permissions and changes nothing |
| S3 file commands | `aws s3 sync`, `cp`, `mv` and `rm` take `--dryrun`, with no hyphen |
| CloudFormation | `aws cloudformation deploy --no-execute-changeset` creates a change set to review |
| Most others | Nothing. Use `aws iam simulate-principal-policy` to check the permission |

### Build a request

```bash
aws ec2 run-instances --generate-cli-skeleton > request.json
aws ec2 run-instances --cli-input-json file://request.json --dry-run
```

`file://` reads text and `fileb://` reads raw bytes. Use `fileb://` for Lambda zip files and KMS plaintext.

## Examples

### Stop if this is the wrong account

```bash
want=111122223333   # EDIT
have=$(aws sts get-caller-identity --query Account --output text) || exit 1
[[ $have == "$want" ]] || { echo "Wrong account: $have" >&2; exit 1; }
```

### Loop over every Region

```bash
export AWS_PAGER=""
for region in $(aws ec2 describe-regions --query 'Regions[].RegionName' --output text); do
  aws ec2 describe-instances --region "$region" \
    --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name]' \
    --output text | sed "s/^/$region\t/"
done
```

`describe-regions` returns only the enabled Regions, so the loop doesn't fail on opt-in Regions. An SCP can still deny some of them; those print an error and the loop continues. For many accounts, use [multi_account_runner.py](../../scripting/python/multi_account_runner.py).

### Find resources by tag, in every Region

```bash
for region in $(aws ec2 describe-regions --query 'Regions[].RegionName' --output text); do
  aws resourcegroupstaggingapi get-resources --region "$region" \
    --tag-filters Key=Application,Values=billing \
    --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n'
done
```

Several `Key=` filters are AND, and several values in one filter are OR. This API returns only resources that are tagged, or once were, so it can't find resources that never had a tag. Resource Explorer can.

### Stop an instance and wait for it

```bash
id=<INSTANCE_ID>   # EDIT
aws ec2 stop-instances --instance-ids "$id" --dry-run
```

`DryRunOperation` means that the call would have been allowed. `UnauthorizedOperation` means that it wouldn't. The CLI exits non-zero in both cases, so test the error text and not the exit code:

```bash
if aws ec2 stop-instances --instance-ids "$id" --dry-run 2>&1 | grep -q DryRunOperation; then
  aws ec2 stop-instances --instance-ids "$id" &&
    aws ec2 wait instance-stopped --instance-ids "$id" &&
    echo stopped
fi
```

To undo it, run `aws ec2 start-instances --instance-ids "$id"`.

### Preview a sync that deletes

```bash
aws s3 sync ./site "s3://<BUCKET_NAME>/" --delete --dryrun
```

Read the `(dryrun) delete:` lines before you remove `--dryrun`.

### Decode an authorization error

```bash
aws sts decode-authorization-message --encoded-message '<MESSAGE>' \
  --query DecodedMessage --output text | jq .
```

This needs `sts:DecodeAuthorizationMessage`. See [decode-access-denied.md](../security-identity/iam/runbooks/decode-access-denied.md).

> [!WARNING]
> Unverified: no command in this file was run, because no AWS account was available.

## Gotchas

- **Waiters give up.** `instance-running` polls every 15 seconds, 40 times, which is 10 minutes, then exits with code 255. The values are in botocore's waiter definitions and differ between waiters. Always check the exit code.
- **A waiter can't tell "not yet" from "never" in every case.** `services-stable` waits the full time while a task crashes repeatedly. Look at the service events in another terminal.
- **`--dry-run` checks permission, not capacity or quotas.** The real call can still fail.
- **`resourcegroupstaggingapi` is regional.** For global resources such as IAM and CloudFront, query `us-east-1`.
- **Tag filters are case-sensitive.** `env` and `Env` are different tags.
- **`aws s3` and `aws s3api` are different tools.** The first copies files and has `--dryrun`. The second is the raw API and has neither.

## Related

- [cli-query-and-output.md](cli-query-and-output.md)
- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [sdk-boto3.md](sdk-boto3.md)
- [Bash pitfalls](../../scripting/bash/pitfalls.md)
