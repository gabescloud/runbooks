# GCP: VMs, networking and containers

A VM lives in a zone, a subnet in a region, and a network covers every region.

[All pages](README.md)

## Look at VMs

### VMs with state and addresses

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute instances list
```

### See the boot log

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute instances get-serial-port-output my-vm --zone=us-central1-a | tail -n 40
```

> The first place to look when a VM is running and nothing answers.

## Get in

### Open a shell with no public address

🟧 **Change** · GCP VM · bash

```bash
gcloud compute ssh my-vm --zone=us-central1-a --tunnel-through-iap
```

> This also creates an SSH key for you the first time. You need the IAP-secured Tunnel User role, and a firewall rule that lets IAP in.

### Let IAP in

🟧 **Change** · GCP project · bash

```bash
gcloud compute firewall-rules create allow-iap --network=my-vpc --direction=INGRESS --allow=tcp:22,tcp:3389 --source-ranges=35.235.240.0/20
```

> The range is the fixed one IAP connects from, listed in its TCP forwarding documentation. It isn't open to the internet.

### Take that rule away

🟥 **Rollback** · GCP project · bash

```bash
gcloud compute firewall-rules delete allow-iap
```

### Find out why SSH fails

🟪 **Test** · GCP VM · bash

```bash
gcloud compute ssh my-vm --zone=us-central1-a --troubleshoot --tunnel-through-iap
```

### Tunnel to RDP

🟧 **Change** · Your machine · bash

```bash
gcloud compute start-iap-tunnel my-windows-vm 3389 --local-host-port=localhost:13389 --zone=us-central1-a
```

> While it runs, connect Remote Desktop to `localhost:13389`.

### Set a Windows password

🟧 **Change** · GCP VM · bash

```bash
gcloud compute reset-windows-password my-windows-vm --zone=us-central1-a --user=jdoe
```

> It prints the new password. If the account exists, its old password stops working.

## Change VMs

### Start, stop and reset

🟧 **Change** · GCP VM · bash

```bash
gcloud compute instances stop my-vm --zone=us-central1-a
gcloud compute instances start my-vm --zone=us-central1-a
```

> `gcloud compute instances reset` is the power button, not a clean restart. A public address that isn't reserved changes after a stop.

### Resize a VM

🟧 **Change** · GCP VM · bash

```bash
gcloud compute instances stop my-vm --zone=us-central1-a
gcloud compute instances set-machine-type my-vm --zone=us-central1-a --machine-type=e2-standard-4
gcloud compute instances start my-vm --zone=us-central1-a
```

### Snapshot a disk, then grow it

🟧 **Change** · GCP project · bash

```bash
gcloud compute snapshots create my-vm-before-resize --source-disk=my-vm --source-disk-zone=us-central1-a
gcloud compute disks resize my-vm --zone=us-central1-a --size=100GB
```

> Disks can't shrink. Most Linux images grow the root filesystem at the next boot. Otherwise see [Linux: disks and storage](linux-storage.md).

## Networking

### Networks, subnets and routes

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute networks list
gcloud compute networks subnets list
gcloud compute routes list
```

### Firewall rules, in the order they apply

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute firewall-rules list --filter='network:my-vpc' --sort-by=priority --format='table(name,direction,priority,sourceRanges.list(),allowed[].map().firewall_rule().list(),targetTags.list())'
```

> The lowest number wins. With no matching rule, traffic in is denied and traffic out is allowed.

### Allow a port from one network

🟧 **Change** · GCP project · bash

```bash
gcloud compute firewall-rules create allow-https-in --network=my-vpc --direction=INGRESS --allow=tcp:443 --source-ranges=10.0.0.0/8 --target-tags=web
```

> Only VMs tagged `web` get this rule. Without `--target-tags` it applies to every VM in the network.

### Remove that rule

🟥 **Rollback** · GCP project · bash

```bash
gcloud compute firewall-rules delete allow-https-in
```

### Can a private VM reach the internet

🟩 **Read-only check** · GCP project · bash

```bash
gcloud compute routers list
gcloud compute routers nats list --router=my-router --region=us-central1
```

> A VM with no public address needs Cloud NAT for that. No router usually means no NAT.

## Containers and databases

### Connect kubectl to a GKE cluster

⬜ **Setup** · Your machine · bash

```bash
gcloud container clusters list
gcloud container clusters get-credentials my-cluster --location=us-central1
```

> If kubectl then asks for a plugin, install `gke-gcloud-auth-plugin`. The rest is in [Kubernetes](kubernetes.md).

### Cloud Run services, and one service's log

🟩 **Read-only check** · GCP project · bash

```bash
gcloud run services list
gcloud run services logs read my-service --region=us-central1 --limit=50
```

### Send Cloud Run traffic back to the last good version

🟥 **Rollback** · GCP project · bash

```bash
gcloud run revisions list --service=my-service --region=us-central1
gcloud run services update-traffic my-service --region=us-central1 --to-revisions=my-service-00007-abc=100
```

> Use a revision name from the first command.

### Sign Docker in to Artifact Registry

🟧 **Change** · Docker host · bash

```bash
gcloud auth configure-docker us-central1-docker.pkg.dev
```

### Databases and their addresses

🟩 **Read-only check** · GCP project · bash

```bash
gcloud sql instances list
```

### Back up a database now

🟧 **Change** · GCP project · bash

```bash
gcloud sql backups create --instance=my-db
gcloud sql backups list --instance=my-db
```

---

_Status: draft, 2026-12-23. Not run against a project. The commands and options were accepted by gcloud 570._
