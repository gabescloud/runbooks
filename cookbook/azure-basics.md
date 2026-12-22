# Azure: CLI basics, access and storage

Works in Azure Cloud Shell or anywhere the `az` CLI is installed.

[All pages](README.md)

## Who am I

### Which subscription am I using

🟩 **Read-only check** · Azure subscription · bash

```bash
az account show --query '{name:name, id:id, user:user.name}' --output table
```

Expect: The subscription you meant. If it's wrong, stop.

### Sign in and choose a subscription

🟧 **Change** · Azure subscription · bash

```bash
az login
az account list --output table
az account set --subscription 'My Subscription'
```

> On a machine with no browser: `az login --use-device-code`.

## Find things

### Everything in a resource group

🟩 **Read-only check** · Azure subscription · bash

```bash
az resource list --resource-group my-rg --output table
```

### Find resources by tag

🟩 **Read-only check** · Azure subscription · bash

```bash
az resource list --tag env=prod --query '[].{name:name, type:type, rg:resourceGroup}' --output table
```

### Search every subscription at once

🟩 **Read-only check** · Azure subscription · bash

```bash
az graph query -q "Resources | where type =~ 'microsoft.compute/virtualmachines' | project name, resourceGroup, location, subscriptionId" --output table
```

> The first use offers to install the `resource-graph` extension.

### Who changed what, last day

🟩 **Read-only check** · Azure subscription · bash

```bash
az monitor activity-log list --resource-group my-rg --offset 1d --query '[].{time:eventTimestamp, who:caller, what:operationName.localizedValue, status:status.value}' --output table
```

## Access

### Who has access here

🟩 **Read-only check** · Azure subscription · bash

```bash
az role assignment list --resource-group my-rg --include-inherited --query '[].{who:principalName, role:roleDefinitionName, scope:scope}' --output table
```

### Grant a role on one resource group

🟧 **Change** · Azure subscription · bash

```bash
SCOPE=$(az group show --name my-rg --query id --output tsv)
az role assignment create --assignee user@example.com --role Reader --scope "$SCOPE"
```

### Take it away

🟥 **Rollback** · Azure subscription · bash

```bash
SCOPE=$(az group show --name my-rg --query id --output tsv)
az role assignment delete --assignee user@example.com --role Reader --scope "$SCOPE"
```

> Changes can take a few minutes to work. Owner doesn't include reading blob data: that needs a role such as Storage Blob Data Reader.

## Storage

### List files in a container

🟩 **Read-only check** · Azure subscription · bash

```bash
az storage blob list --account-name mystorageacct --container-name data --auth-mode login --query '[].{name:name, size:properties.contentLength}' --output table
```

### Upload and download

🟧 **Change** · Azure subscription · bash

```bash
az storage blob upload --account-name mystorageacct --container-name data --name report.pdf --file ./report.pdf --auth-mode login
az storage blob download --account-name mystorageacct --container-name data --name report.pdf --file ./report.pdf --auth-mode login
```

### Is public blob access allowed

🟩 **Read-only check** · Azure subscription · bash

```bash
az storage account list --query '[].{name:name, publicBlob:allowBlobPublicAccess, tls:minimumTlsVersion}' --output table
```

---

_Status: draft, 2026-12-22. Not run against a subscription. Commands and options match the Azure CLI 2.94 help._
