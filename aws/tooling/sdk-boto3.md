---
title: "boto3 patterns"
type: guide
status: draft
summary: "Sessions, credentials, pagination, waiters, retries, role assumption and error handling in the AWS SDK for Python."
tags: [aws, python, boto3, sdk]
applies_to: ["boto3 1.45.6", "botocore 1.43.62", "Python 3.10+"]
last_verified: 2026-12-22
sources:
  - https://docs.aws.amazon.com/boto3/latest/guide/credentials.html
  - https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html
  - https://docs.aws.amazon.com/sdkref/latest/guide/settings-reference.html
owner: W1-06
---

# boto3 patterns

## Overview

boto3 is the AWS SDK for Python. Its core, botocore, builds every client from the service's API model, so method names, parameters and errors follow the API closely. The same credential setup works here and in the CLI. For script structure and style, see [standards.md](../../scripting/python/standards.md).

## How it works

| Object | What it is | Use it |
|---|---|---|
| `Session` | Credentials, Region and profile | Create one for each identity, and pass it around |
| Client | One method for each API operation, returns dicts | The default choice |
| Resource | Object-style wrapper | Existing code only |

Resources exist for nine services (CloudFormation, CloudWatch, DynamoDB, EC2, Glacier, IAM, S3, SNS and SQS). Newer services have only clients.

`boto3.client(...)` uses a hidden default session. That's fine in a short script. As soon as you use two accounts, create sessions explicitly.

### Credential chain

boto3 uses the first of these that works:

1. Keys passed to `client()` or `Session()`
2. Environment variables
3. Role in the profile (`role_arn` with `source_profile` or `credential_source`)
4. Web identity token (EKS IRSA)
5. IAM Identity Center profile
6. Credentials file, then other profile sources such as `credential_process` and the config file
7. Container credentials (ECS, EKS Pod Identity)
8. EC2 instance profile

`Session(profile_name=...)` skips environment keys, the same as `--profile` in the CLI. `AWS_PROFILE` doesn't. See [cli-setup-and-profiles.md](cli-setup-and-profiles.md).

Creating a client doesn't check credentials. `NoCredentialsError` or `ExpiredToken` appears on the first call.

## Key decisions and trade-offs

### Retry modes

| Mode | Attempts, including the first | Pick it when |
|---|---|---|
| `standard` | 3 (4 for DynamoDB) | Default in this version |
| `adaptive` | 3, and it slows itself down when throttled | One client makes many calls to one API. A throttle on one resource slows all calls on that client |
| `legacy` | Usually 5 | Only if you depend on the old behavior |

> [!IMPORTANT]
> `standard` is the default in botocore 1.43.62. In older versions it was `legacy`. If your script needs a certain number of attempts, set it, so that an upgrade doesn't change it.

```python
import boto3
from botocore.config import Config

config = Config(retries={"mode": "standard", "total_max_attempts": 8})
ec2 = boto3.client("ec2", region_name="us-east-1", config=config)
```

Use `total_max_attempts`, which counts the first call, as `AWS_MAX_ATTEMPTS` does. `max_attempts` in the same dict counts only the retries.

## Common tasks

### Confirm the account first

```python
import sys

import boto3

session = boto3.Session(profile_name="dev", region_name="us-east-1")
account = session.client("sts").get_caller_identity()["Account"]
if account != "111122223333":
    sys.exit(f"Wrong account: {account}")
```

### Read every page

List calls return one page. Code that reads only the first page works in a small test account and silently drops data in a large one.

```python
dynamodb = session.client("dynamodb")
paginator = dynamodb.get_paginator("list_tables")
names = [name for page in paginator.paginate() for name in page["TableNames"]]
```

`client.can_paginate("list_tables")` tells you whether an operation has a paginator. An empty page can leave the list key out, so for services such as S3 use `page.get("Contents", [])`.

### Wait for a state

```python
from botocore.exceptions import WaiterError

try:
    ec2.get_waiter("instance_running").wait(
        InstanceIds=["i-0123456789abcdef0"],
        WaiterConfig={"Delay": 10, "MaxAttempts": 30},
    )
except WaiterError as exc:
    sys.exit(f"Instance didn't start: {exc}")
```

Without `WaiterConfig`, `instance_running` polls every 15 seconds, up to 40 times. `client.waiter_names` lists what a client offers.

### Assume a role

```python
def assume(session: boto3.Session, role_arn: str, name: str) -> boto3.Session:
    """Return a session for the role. Its credentials don't refresh."""
    creds = session.client("sts").assume_role(RoleArn=role_arn, RoleSessionName=name)["Credentials"]
    return boto3.Session(
        aws_access_key_id=creds["AccessKeyId"],
        aws_secret_access_key=creds["SecretAccessKey"],
        aws_session_token=creds["SessionToken"],
        region_name=session.region_name,
    )


target = assume(session, "arn:aws:iam::444455556666:role/<ROLE_NAME>", "inventory")
s3 = target.client("s3")
```

This suits jobs that finish within an hour. For longer ones, put the role in a profile with `role_arn` and `source_profile`, and use `Session(profile_name=...)`. botocore then calls `AssumeRole` again before the credentials expire. Each chained session still lasts at most an hour, but the refresh hides it. For many accounts, use [multi_account_runner.py](../../scripting/python/multi_account_runner.py).

### Handle errors

Two families matter. `ClientError` means that AWS answered with an error. `BotoCoreError` means that the call failed on your side: no credentials, no network or bad parameters.

```python
from botocore.exceptions import BotoCoreError, ClientError

try:
    s3.head_bucket(Bucket="<BUCKET_NAME>")
except ClientError as exc:
    code = exc.response["Error"]["Code"]
    if code == "404":
        print("bucket doesn't exist")
    elif code == "403":
        print("bucket exists, no access")
    else:
        raise
except BotoCoreError as exc:
    sys.exit(f"Couldn't reach AWS: {exc}")
```

Compare the code and never the message text. Many operations also have named exceptions on the client, which read better:

```python
try:
    dynamodb.describe_table(TableName="example")
except dynamodb.exceptions.ResourceNotFoundException as exc:
    print(exc)
```

```text
An error occurred (ResourceNotFoundException) when calling the DescribeTable operation: Requested resource not found
```

`HEAD` requests have no body, so `head_bucket` and `head_object` return the bare status (`404`) as the code, where `get_object` returns `NoSuchKey`.

### Test without AWS

`Stubber` checks parameters against the API model and returns canned responses. No request is sent.

```python
from botocore.stub import Stubber

with Stubber(dynamodb) as stub:
    stub.add_response("list_tables", {"TableNames": ["orders"]})
    assert dynamodb.list_tables()["TableNames"] == ["orders"]
```

> [!WARNING]
> Unverified: only the error codes and the `ResourceNotFoundException` output were produced by running code, with a stubbed client. The retry and `instance_running` defaults were read from the installed version. The account check, pagination, waiter, role and `Stubber` examples weren't executed.

## Gotchas and limits

- **Sessions and resources aren't thread-safe; clients generally are.** Create clients in the main thread and share them, or create one session for each thread.
- **Set the Region explicitly.** `NoRegionError` appears when you create the client. A default Region from somebody's profile is worse, because the script runs in the wrong place.
- **Times are timezone-aware.** Compare them with `datetime.now(timezone.utc)`. A naive `datetime` raises `TypeError`.
- **Lambda bundles its own boto3**, which can be older than yours. Package your own version if you need a recent feature.
- **Create clients once.** Loading the API model is slow, so don't do it in a loop or on each Lambda invocation.

## Security and cost notes

Never put keys in code or pass them from your own config file. Leave the arguments out and let the chain find a role. `boto3.set_stream_logger("")` logs full requests and responses, including secrets.

## Related

- [cli-setup-and-profiles.md](cli-setup-and-profiles.md)
- [boto3 patterns for scripts](../../scripting/python/boto3-patterns.md)
- [Roles and STS](../security-identity/iam/concepts/roles-and-sts.md)
