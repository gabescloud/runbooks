# AWS: VPC and load balancers

When two things in AWS can't talk to each other.

[All pages](README.md)

## Look

### VPCs and subnets

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-vpcs --query 'Vpcs[].[VpcId,CidrBlock,Tags[?Key==`Name`]|[0].Value]' --output table
aws ec2 describe-subnets --filters Name=vpc-id,Values=vpc-0123456789abcdef0 --query 'Subnets[].[SubnetId,AvailabilityZone,CidrBlock,AvailableIpAddressCount]' --output table
```

### Routes for one subnet

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-route-tables --filters Name=association.subnet-id,Values=subnet-0123456789abcdef0 --query 'RouteTables[].Routes[]' --output table
```

> Empty output means the subnet uses the VPC's main route table. A public subnet has `0.0.0.0/0` going to an `igw-`.

### Security group rules

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-security-group-rules --filters Name=group-id,Values=sg-0123456789abcdef0 --query 'SecurityGroupRules[].[IsEgress,IpProtocol,FromPort,ToPort,CidrIpv4,ReferencedGroupInfo.GroupId]' --output table
```

### Security groups open to the internet

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-security-groups --query "SecurityGroups[?IpPermissions[?IpRanges[?ends_with(CidrIp, '/0')] || Ipv6Ranges[?ends_with(CidrIpv6, '/0')]]].[GroupId,GroupName]" --output table
```

> It covers IPv4 and IPv6. 80 and 443 on a load balancer are normal. SSH, RDP or a database port here is a problem to fix today.

### What's using a security group

🟩 **Read-only check** · AWS account · bash

```bash
aws ec2 describe-network-interfaces --filters Name=group-id,Values=sg-0123456789abcdef0 --query 'NetworkInterfaces[].[NetworkInterfaceId,InterfaceType,Description]' --output table
```

## Change

### Allow a port from one network

🟧 **Change** · AWS account · bash

```bash
aws ec2 authorize-security-group-ingress --group-id sg-0123456789abcdef0 --protocol tcp --port 443 --cidr 10.0.0.0/8
```

### Remove that rule

🟥 **Rollback** · AWS account · bash

```bash
aws ec2 revoke-security-group-ingress --group-id sg-0123456789abcdef0 --protocol tcp --port 443 --cidr 10.0.0.0/8
```

## Can A reach B

### Let AWS trace the path

🟧 **Change** · AWS account · bash

```bash
P=$(aws ec2 create-network-insights-path --source i-0123456789abcdef0 --destination i-0fedcba9876543210 --protocol tcp --destination-port 443 --query NetworkInsightsPath.NetworkInsightsPathId --output text)
A=$(aws ec2 start-network-insights-analysis --network-insights-path-id "$P" --query NetworkInsightsAnalysis.NetworkInsightsAnalysisId --output text)
sleep 30
aws ec2 describe-network-insights-analyses --network-insights-analysis-ids "$A" --query 'NetworkInsightsAnalyses[].[Status,NetworkPathFound,Explanations[0].ExplanationCode]' --output text
```

Expect: `succeeded True`. When it's `False`, the last value names what's blocking it. Each analysis has a small charge.

> By hand, check: the route both ways, the security group on both ends, network ACLs (they need the return ports 1024-65535 open), the firewall on the host, then whether anything is listening.

## Load balancers

### Why is a target unhealthy

🟩 **Read-only check** · AWS account · bash

```bash
TG=arn:aws:elasticloadbalancing:us-east-1:111122223333:targetgroup/web/0123456789abcdef   # EDIT
aws elbv2 describe-target-health --target-group-arn "$TG" --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State,TargetHealth.Reason,TargetHealth.Description]' --output table
```

> `Target.Timeout` is usually a security group. `Target.ResponseCodeMismatch` is the wrong path, or an app error.

> 502: the target closed the connection or sent garbage. 503: no healthy targets. 504: the target was too slow.

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
