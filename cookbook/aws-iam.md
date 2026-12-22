# AWS: IAM

Who can do what, and why it says AccessDenied.

[All pages](README.md)

## Look

### What a role can do, and who can use it

🟩 **Read-only check** · AWS account · bash

```bash
aws iam get-role --role-name my-role --query Role.AssumeRolePolicyDocument
aws iam list-attached-role-policies --role-name my-role
aws iam list-role-policies --role-name my-role
```

### Read a managed policy

🟩 **Read-only check** · AWS account · bash

```bash
ARN=arn:aws:iam::aws:policy/ReadOnlyAccess
V=$(aws iam get-policy --policy-arn "$ARN" --query Policy.DefaultVersionId --output text)
aws iam get-policy-version --policy-arn "$ARN" --version-id "$V" --query PolicyVersion.Document
```

### Old access keys, and users without MFA

🟩 **Read-only check** · AWS account · bash

```bash
aws iam generate-credential-report
aws iam get-credential-report --query Content --output text | base64 -d | cut -d, -f1,4,8,9,10
```

> The report takes a few seconds to generate. If the second command says it isn't ready, run it again.

### When a key was last used

🟩 **Read-only check** · AWS account · bash

```bash
aws iam get-access-key-last-used --access-key-id AKIAIOSFODNN7EXAMPLE
```

## Test before you attach

### Would this role be allowed to do that

🟪 **Test** · AWS account · bash

```bash
aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::111122223333:role/my-role --action-names s3:GetObject --resource-arns 'arn:aws:s3:::my-bucket/*' --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output text
```

Expect: `s3:GetObject allowed`. The same tool has a web page: [IAM policy simulator](https://policysim.aws.amazon.com/).

### Check a policy file for mistakes

🟪 **Test** · AWS account · bash

```bash
aws accessanalyzer validate-policy --policy-type IDENTITY_POLICY --policy-document file://policy.json --query 'findings[].[findingType,issueCode,findingDetails]' --output text
```

Expect: No output means no findings.

## AccessDenied

### See what was denied, and to whom

🟩 **Read-only check** · AWS account · bash

```bash
aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=RunInstances --max-results 5 --query 'Events[].CloudTrailEvent' --output text
```

> Check in this order: the error text (it often names the policy type), an explicit deny, the service control policy, the permissions boundary, the resource's own policy, then the KMS key policy. An allow never beats an explicit deny.

## Change

### Create a role for EC2 with Session Manager access

🟧 **Change** · AWS account · bash

```bash
cat > trust.json <<'JSON'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}
JSON
aws iam create-role --role-name ec2-ssm --assume-role-policy-document file://trust.json
aws iam attach-role-policy --role-name ec2-ssm --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam create-instance-profile --instance-profile-name ec2-ssm
aws iam add-role-to-instance-profile --instance-profile-name ec2-ssm --role-name ec2-ssm
```

### Attach it to a running instance

🟧 **Change** · AWS account · bash

```bash
aws ec2 associate-iam-instance-profile --instance-id i-0123456789abcdef0 --iam-instance-profile Name=ec2-ssm
```

### Turn off a leaked access key now

🟧 **Change** · AWS account · bash

```bash
aws iam update-access-key --user-name jdoe --access-key-id AKIAIOSFODNN7EXAMPLE --status Inactive
```

> Then find out what it did in CloudTrail, and check for new users, keys and roles. Temporary sessions made with that key keep working until they expire.

### Turn it back on

🟥 **Rollback** · AWS account · bash

```bash
aws iam update-access-key --user-name jdoe --access-key-id AKIAIOSFODNN7EXAMPLE --status Active
```

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
