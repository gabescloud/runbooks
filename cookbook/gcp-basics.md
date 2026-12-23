# GCP: CLI basics, access and storage

Run the first card before any change. Most GCP mistakes are the right command in the wrong project.

[All pages](README.md)

## Start here

### Which account and project am I using

🟩 **Read-only check** · GCP project · bash

```bash
gcloud config list
gcloud auth list
```

### Sign in and choose a project

⬜ **Setup** · Your machine · bash

```bash
gcloud auth login
gcloud projects list
gcloud config set project my-project
```

> Terraform and code use a separate sign-in: `gcloud auth application-default login`.

### Keep work and lab apart

⬜ **Setup** · Your machine · bash

```bash
gcloud config configurations create lab
gcloud config set project my-lab-project
gcloud config configurations activate default
```

> Like AWS profiles. For one command, use `--configuration=lab`.

### Which APIs are on

🟩 **Read-only check** · GCP project · bash

```bash
gcloud services list --enabled
```

### Turn an API on

🟧 **Change** · GCP project · bash

```bash
gcloud services enable compute.googleapis.com
```

> "API has not been used in project" always means this. It can take a few minutes to work.

### Get only the fields you want

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute instances list --filter='status=RUNNING' --format='table(name,zone.basename(),networkInterfaces[0].networkIP)'
gcloud config get-value project
```

> `--format=json` shows every field name you can use.

## Access

### Who has access to this project

🟩 **Read-only check** · GCP project · bash

```bash
gcloud projects get-iam-policy my-project --flatten='bindings[].members' --format='table(bindings.role,bindings.members)'
```

> Access also comes down from the folder and the organization, and this doesn't show those.

### What can one person do

🟩 **Read-only check** · GCP project · bash

```bash
gcloud projects get-iam-policy my-project --flatten='bindings[].members' --filter='bindings.members:jdoe@example.com' --format='value(bindings.role)'
```

> Roles given to a group don't show up under the person.

### Give someone a role

🟧 **Change** · GCP project · bash

```bash
gcloud projects add-iam-policy-binding my-project --member='user:jdoe@example.com' --role='roles/compute.viewer'
```

> Avoid `roles/owner` and `roles/editor`. They cover nearly everything.

### Take it away

🟥 **Rollback** · GCP project · bash

```bash
gcloud projects remove-iam-policy-binding my-project --member='user:jdoe@example.com' --role='roles/compute.viewer'
```

### Service accounts, and the keys they have

🟩 **Read-only check** · GCP project · bash

```bash
gcloud iam service-accounts list
gcloud iam service-accounts keys list --iam-account=my-app@my-project.iam.gserviceaccount.com --managed-by=user
```

> A key in that list is a password that doesn't expire by default. No keys is best.

## Storage

### Buckets, contents and total size

🟩 **Read-only check** · GCP project · bash

```bash
gcloud storage buckets list --format='table(name,location,default_storage_class)'
gcloud storage ls -l gs://my-bucket/
gcloud storage du -s gs://my-bucket
```

### Copy up and down

🟧 **Change** · GCP project · bash

```bash
gcloud storage cp report.pdf gs://my-bucket/reports/
gcloud storage cp gs://my-bucket/reports/report.pdf .
```

### Preview a sync

🟪 **Test** · GCP project · bash

```bash
gcloud storage rsync ./site gs://my-bucket/site --recursive --delete-unmatched-destination-objects --dry-run
```

### Sync a folder

🟧 **Change** · GCP project · bash

```bash
gcloud storage rsync ./site gs://my-bucket/site --recursive --delete-unmatched-destination-objects
```

> `--delete-unmatched-destination-objects` removes files that aren't in the source.

### Is this bucket public

🟩 **Read-only check** · GCP project · bash

```bash
gcloud storage buckets get-iam-policy gs://my-bucket --flatten='bindings[].members' --format='value(bindings.role,bindings.members)' | grep -E 'allUsers|allAuthenticatedUsers'
```

> No output means the bucket's policy doesn't make it public. Older buckets can also have public access on single files.

### Block public access

🟧 **Change** · GCP project · bash

```bash
gcloud storage buckets update gs://my-bucket --public-access-prevention
```

### Keep old versions of files

🟧 **Change** · GCP project · bash

```bash
gcloud storage buckets update gs://my-bucket --versioning
```

> Old versions cost money. Pair it with a lifecycle rule.

## Logs and cost

### Errors from the last hour

🟩 **Read-only check** · GCP project · bash

```bash
gcloud logging read 'severity>=ERROR' --freshness=1h --limit=20 --format='table(timestamp,resource.type,textPayload)'
```

> An empty text column means the message is structured. Use `--format=json` to read it.

### Who changed what, last day

🟩 **Read-only check** · GCP project · bash

```bash
gcloud logging read 'logName:"cloudaudit.googleapis.com%2Factivity"' --freshness=1d --limit=20 --format='table(timestamp,protoPayload.authenticationInfo.principalEmail,protoPayload.methodName,protoPayload.resourceName)'
```

### Is billing on, and to which account

🟩 **Read-only check** · GCP project · bash

```bash
gcloud billing projects describe my-project
```

> The CLI has no cost report. Use Billing, Reports in the console, and set a budget alert.

---

_Status: draft, 2026-12-23. Not run against a project. The commands and options were accepted by gcloud 570._
