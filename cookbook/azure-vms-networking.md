# Azure: VMs and networking

Find it, get into it, and work out what's blocking it.

[All pages](README.md)

## VMs

### VMs with power state and addresses

🟩 **Read-only check** · Azure subscription · bash

```bash
az vm list --show-details --query '[].{name:name, rg:resourceGroup, state:powerState, private:privateIps, public:publicIps, size:hardwareProfile.vmSize}' --output table
```

### Start or restart

🟧 **Change** · Azure subscription · bash

```bash
az vm start --resource-group my-rg --name my-vm
az vm restart --resource-group my-rg --name my-vm
```

### Stop, and stop paying for it

🟧 **Change** · Azure subscription · bash

```bash
az vm deallocate --resource-group my-rg --name my-vm
```

> Use `deallocate`, not `stop`. A stopped VM that isn't deallocated is still billed.

### Run a command inside a VM you can't log in to

🟩 **Read-only check** · Azure subscription · bash

```bash
az vm run-command invoke --resource-group my-rg --name my-vm --command-id RunShellScript --scripts 'uptime' 'df -h'
```

> For Windows: `--command-id RunPowerShellScript --scripts 'Get-Service'`.

### Reset a login

🟧 **Change** · Azure subscription · bash

```bash
az vm user update --resource-group my-rg --name my-vm --username azureuser --ssh-key-value ~/.ssh/id_ed25519.pub
```

> For Windows, use `--password`. Avoid leaving the password in your shell history.

### See the boot log

🟩 **Read-only check** · Azure subscription · bash

```bash
az vm boot-diagnostics get-boot-log --resource-group my-rg --name my-vm
```

### Resize a VM

🟧 **Change** · Azure subscription · bash

```bash
az vm list-vm-resize-options --resource-group my-rg --name my-vm --output table
az vm resize --resource-group my-rg --name my-vm --size Standard_D4s_v5
```

> This restarts the VM. If the size isn't listed, deallocate the VM and look again.

### Grow a disk

🟧 **Change** · Azure subscription · bash

```bash
az vm deallocate --resource-group my-rg --name my-vm
az disk update --resource-group my-rg --name my-disk --size-gb 256
az vm start --resource-group my-rg --name my-vm
```

> Then grow the filesystem: [Linux](linux-storage.md) or [Windows](windows-storage.md). Disks can't shrink.

## Networking

### Networks and subnets

🟩 **Read-only check** · Azure subscription · bash

```bash
az network vnet list --query '[].{name:name, rg:resourceGroup, space:addressSpace.addressPrefixes[0]}' --output table
az network vnet subnet list --resource-group my-rg --vnet-name my-vnet --query '[].{name:name, prefix:addressPrefix}' --output table
```

### Firewall rules and routes that really apply to a VM

🟩 **Read-only check** · Azure subscription · bash

```bash
az network nic list-effective-nsg --resource-group my-rg --name my-nic
az network nic show-effective-route-table --resource-group my-rg --name my-nic --output table
```

> The VM must be running. The subnet's rules and the network card's rules both apply.

### Would this traffic be allowed

🟪 **Test** · Azure subscription · bash

```bash
az network watcher test-ip-flow --resource-group my-rg --vm my-vm --direction Inbound --protocol TCP --local 10.0.1.4:443 --remote 203.0.113.10:50000
```

Expect: `Allow` or `Deny`, and the name of the rule that decided.

### Allow a port

🟧 **Change** · Azure subscription · bash

```bash
az network nsg rule create --resource-group my-rg --nsg-name my-nsg --name AllowHttpsIn --priority 200 --direction Inbound --access Allow --protocol Tcp --destination-port-ranges 443 --source-address-prefixes 10.0.0.0/8
```

### Remove that rule

🟥 **Rollback** · Azure subscription · bash

```bash
az network nsg rule delete --resource-group my-rg --nsg-name my-nsg --name AllowHttpsIn
```

---

_Status: draft, 2026-12-22. Not run against a subscription. Commands and options match the Azure CLI 2.94 help._
