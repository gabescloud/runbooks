# AWS: CLI basics

Works in CloudShell or on any machine with AWS CLI v2. **Run the first check before anything else, every time.**

[All pages](README.md)

## Who am I

### Which account and role am I using

🟩 **Read-only check** · AWS account · bash

```bash
aws sts get-caller-identity
aws configure list
```

Expect: The account ID you meant. If it's wrong, stop.

### Set up single sign-on

🟧 **Change** · Your machine · bash

```bash
aws configure sso
aws sso login --profile dev
```

### Pick a profile and Region for this shell

⬜ **Setup** · Your machine · bash

```bash
export AWS_PROFILE=dev
export AWS_REGION=us-east-1
```

> PowerShell: `$env:AWS_PROFILE = 'dev'`

### Use a role in another account

🟧 **Change** · Your machine · bash

```bash
aws configure set role_arn arn:aws:iam::444455556666:role/ops --profile ops
aws configure set source_profile dev --profile ops
aws sts get-caller-identity --profile ops
```

## Get useful output

### Pick the fields you want

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-instances --query 'Reservations[].Instances[].[InstanceId,State.Name,InstanceType,PrivateIpAddress]' --output table
```

> `--query` filters after everything has downloaded. `--filters` filters on the server, so it's faster. Use both.

### Run a command in every Region

🟩 **Read-only check** · AWS account · bash

```bash
for r in $(aws ec2 describe-regions --query 'Regions[].RegionName' --output text); do
  echo "== $r"
  aws ec2 describe-instances --region "$r" --query 'Reservations[].Instances[].InstanceId' --output text
done
```

### Find anything by tag

🟩 **Read-only check** · AWS account · bash

```bash
aws resourcegroupstaggingapi get-resources --tag-filters Key=Environment,Values=prod --query 'ResourceTagMappingList[].ResourceARN' --output text
```

## Errors

### Decode an "encoded authorization failure message"

🟩 **Read-only check** · AWS account · bash

```bash
MSG='paste-the-encoded-message'   # EDIT
aws sts decode-authorization-message --encoded-message "$MSG" --query DecodedMessage --output text | jq .
```

### Check permission without doing it

🟪 **Test** · AWS account · bash

```bash
aws ec2 stop-instances --instance-ids i-0123456789abcdef0 --dry-run
```

Expect: `DryRunOperation` means you're allowed. `UnauthorizedOperation` means you aren't. EC2 commands support this; most other services don't.

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
