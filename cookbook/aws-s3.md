# AWS: S3

Copy it, share it, lock it down, get it back.

[All pages](README.md)

## Look

### Buckets, contents and total size

🟩 **Read-only check** · AWS account · bash

```bash
aws s3 ls
aws s3 ls s3://my-bucket/path/
aws s3 ls s3://my-bucket --recursive --human-readable --summarize | tail -2
```

### Is this bucket public

🟩 **Read-only check** · AWS account · bash

```bash
aws s3api get-public-access-block --bucket my-bucket
aws s3api get-bucket-policy-status --bucket my-bucket
```

Expect: Four `true` values, and `"IsPublic": false`.

> `NoSuchBucketPolicy` just means that the bucket has no policy.

### Read the bucket's policy, encryption and versioning

🟩 **Read-only check** · AWS account · bash

```bash
aws s3api get-bucket-policy --bucket my-bucket --query Policy --output text | jq .
aws s3api get-bucket-encryption --bucket my-bucket
aws s3api get-bucket-versioning --bucket my-bucket
```

> Empty output from the last one means versioning was never turned on.

## Move data

### Copy up and down

🟧 **Change** · AWS account · bash

```bash
aws s3 cp ./file.txt s3://my-bucket/path/
aws s3 cp s3://my-bucket/path/file.txt .
```

### Preview a sync

🟪 **Test** · AWS account · bash

```bash
aws s3 sync ./site s3://my-bucket --delete --dryrun
```

### Sync a folder

🟧 **Change** · AWS account · bash

```bash
aws s3 sync ./site s3://my-bucket --delete
```

> **`--delete` removes anything in the bucket that isn't in the folder.** Always preview it.

### Make a temporary download link

🟧 **Change** · AWS account · bash

```bash
aws s3 presign s3://my-bucket/report.pdf --expires-in 3600
```

> If you're using a role, the link dies when the role's session does, even if you asked for longer.
> Anyone with the link can download the file until it expires. Keep the time short.

## Protect

### Block all public access

🟧 **Change** · AWS account · bash

```bash
aws s3api put-public-access-block --bucket my-bucket --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
```

### Turn on versioning

🟧 **Change** · AWS account · bash

```bash
aws s3api put-bucket-versioning --bucket my-bucket --versioning-configuration Status=Enabled
```

## Recover

### Find a deleted file's versions

🟩 **Read-only check** · AWS account · bash

```bash
aws s3api list-object-versions --bucket my-bucket --prefix path/file.txt --query '{Versions:Versions[].[VersionId,LastModified],DeleteMarkers:DeleteMarkers[].[VersionId,IsLatest]}'
```

### Bring back a deleted file

🟧 **Change** · AWS account · bash

```bash
aws s3api delete-object --bucket my-bucket --key path/file.txt --version-id DELETE_MARKER_VERSION_ID
```

> This only works if versioning was on. You're deleting the delete marker, so use its version ID and not the file's.

---

_Status: draft, 2026-12-22. Not run against an account. Options and parameters were accepted by the AWS CLI offline, except `s3`, `configure`, `sso`, `logs tail`, `ssm start-session`, `lambda invoke` and `ecr`/`eks` login commands, which have no offline check._
