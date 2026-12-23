# Terraform

OpenTofu takes the same commands: replace `terraform` with `tofu`.

[All pages](README.md)

## The loop

### Set up a folder

🟧 **Change** · Your machine · bash

```bash
terraform init
```

### Check, then preview

🟪 **Test** · Your machine · bash

```bash
terraform fmt -check -recursive
terraform validate
terraform plan -out tfplan
```

Expect: Read the last line: `Plan: X to add, Y to change, Z to destroy`. Look for `must be replaced`, which means delete and recreate.

### Apply exactly what you previewed

🟧 **Change** · Your machine · bash

```bash
terraform apply tfplan
```

### Apply different values per environment

🟧 **Change** · Your machine · bash

```bash
terraform plan -var-file=prod.tfvars -out tfplan
```

## State

### What does Terraform manage

🟩 **Read-only check** · Your machine · bash

```bash
terraform state list
terraform state show aws_instance.web
```

### Back up the state before touching it

🟧 **Change** · Your machine · bash

```bash
umask 077
terraform state pull > "state-$(date +%F-%H%M).json"
```

> State holds secrets in plain text. Don't commit this file.

### Rename something without destroying it

🟧 **Change** · Your machine · bash

```bash
terraform state mv aws_instance.web aws_instance.frontend
terraform plan
```

Expect: `No changes`, once the code uses the new name.

### Bring an existing resource under Terraform

🟧 **Change** · Your machine · bash

```bash
terraform import aws_s3_bucket.logs my-existing-bucket
terraform plan
```

### Stop managing a resource without deleting it

🟧 **Change** · Your machine · bash

```bash
terraform state rm aws_instance.legacy
```

> Remove it from the code as well, or the next apply creates a new one.

## Trouble

### Has someone changed things by hand

🟪 **Test** · Your machine · bash

```bash
terraform plan -refresh-only
```

### Rebuild one broken resource

🟧 **Change** · Your machine · bash

```bash
terraform apply -replace=aws_instance.web
```

> This deletes it and makes a new one. **On a database or a disk, that deletes the data.**

### Clear a stuck lock

🟧 **Change** · Your machine · bash

```bash
terraform force-unlock LOCK_ID
```

> First make sure that nobody else is running an apply. The lock ID is in the error message.

### Get debug output

🟩 **Read-only check** · Your machine · bash

```bash
umask 077
TF_LOG=DEBUG terraform plan 2> debug.log
```

> The log can contain secrets. Delete it when you're done.

### Destroy everything in this folder

🟧 **Change** · Your machine · bash

```bash
terraform plan -destroy
terraform destroy
```

> **There's no undo.** Read the plan first.

---

_Status: draft, 2026-12-22. Options accepted by OpenTofu 1.9. Not run against real infrastructure._
