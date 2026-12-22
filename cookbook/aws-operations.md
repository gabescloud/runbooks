# AWS: logs, databases and cost

The rest of the daily list.

[All pages](README.md)

## Logs

### Tail a log group

🟩 **Read-only check** · AWS account · bash

```bash
aws logs tail /aws/lambda/my-function --since 1h --follow
```

### Search a log group for errors

🟩 **Read-only check** · AWS account · bash

```bash
aws logs filter-log-events --log-group-name /aws/lambda/my-function --filter-pattern '?ERROR ?Exception' --start-time "$(date -d '1 hour ago' +%s)000" --query 'events[].message' --output text
```

> On macOS, use `$(date -v-1H +%s)000`.

### Log groups that keep everything forever

🟩 **Read-only check** · AWS account · bash

```bash
aws logs describe-log-groups --query 'logGroups[?!retentionInDays].[logGroupName,storedBytes]' --output table
```

### Set retention

🟧 **Change** · AWS account · bash

```bash
aws logs put-retention-policy --log-group-name /aws/lambda/my-function --retention-in-days 30
```

> This deletes anything older than 30 days.

### Who changed this resource

🟩 **Read-only check** · AWS account · bash

```bash
aws cloudtrail lookup-events --lookup-attributes AttributeKey=ResourceName,AttributeValue=sg-0123456789abcdef0 --query 'Events[].[EventTime,Username,EventName]' --output table
```

> This covers the last 90 days in one Region. Data events, such as S3 object reads, aren't included.

## RDS

### Databases and their endpoints

🟩 **Read-only check** · AWS account · bash

```bash
aws rds describe-db-instances --query 'DBInstances[].[DBInstanceIdentifier,Engine,EngineVersion,DBInstanceStatus,MultiAZ,Endpoint.Address]' --output table
```

### Take a snapshot

🟧 **Change** · AWS account · bash

```bash
aws rds create-db-snapshot --db-instance-identifier mydb --db-snapshot-identifier "mydb-$(date +%F-%H%M)"
```

### Restore to a point in time

🟧 **Change** · AWS account · bash

```bash
aws rds restore-db-instance-to-point-in-time --source-db-instance-identifier mydb --target-db-instance-identifier mydb-restored --use-latest-restorable-time
```

> This always creates a **new** instance with a new endpoint. Set its security group and parameter group yourself.

## Lambda

### Run a function and see its log

🟪 **Test** · AWS account · bash

```bash
aws lambda invoke --function-name my-function --cli-binary-format raw-in-base64-out --payload '{"test":true}' --log-type Tail --query LogResult --output text out.json | base64 -d
```

> This really runs the function.

## Cost

### This month's cost by service

🟩 **Read-only check** · AWS account · bash

```bash
aws ce get-cost-and-usage --time-period "Start=$(date +%Y-%m-01),End=$(date -d tomorrow +%F)" --granularity MONTHLY --metrics UnblendedCost --group-by Type=DIMENSION,Key=SERVICE --query 'ResultsByTime[].Groups[].[Keys[0],Metrics.UnblendedCost.Amount]' --output table
```

> AWS charges a small fee for each Cost Explorer API request.

### Easy waste: loose volumes and idle addresses

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-volumes --filters Name=status,Values=available --query 'Volumes[].[VolumeId,Size,CreateTime]' --output table
aws ec2 describe-addresses --query 'Addresses[?!AssociationId].[PublicIp,AllocationId]' --output table
```

> Both check one Region. Loop over Regions with the recipe in [AWS CLI basics](aws-cli.md).

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
