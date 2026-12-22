# W1-09: Multi-cloud crosswalks

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-09 exactly as specified in plan/wave-1/W1-09-multi-cloud-crosswalks.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-09 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 3 files and 1 folder READMEs |
| Linked by | Every Azure and GCP folder README, multi-cloud connectivity and identity (W5-07), migrations (W5-04, W5-05). |

## Mission

Build the AWS, Azure and GCP crosswalks that Azure and GCP docs use to name their AWS analog and the differences that bite. Write them from current documentation now; W5-09 refreshes them against what the cloud packages wrote.

## Boundaries

Cross-cloud connectivity, workload identity and the HA VPN runbooks are W5-07. You own `multi-cloud/README.md`.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### multi-cloud/

#### `multi-cloud/service-crosswalk.md` (reference)

AWS to Azure to GCP equivalents by category.

Must cover:

- table per category with a differences-that-bite column
- false friends (resource group, NSG vs NACL, project vs account)

#### `multi-cloud/identity-crosswalk.md` (guide)

Identity models compared.

Must cover:

- IAM identity + resource policies vs Entra + ARM RBAC planes vs GCP bindings
- trust policy analogs (federated credentials, WIF)
- where no analog exists

#### `multi-cloud/networking-crosswalk.md` (guide)

Network models compared.

Must cover:

- VPC scope regional/regional/global
- subnet scope AZ/regional/regional
- stateful filters
- no Azure/GCP NACL twin
- peering transitivity
- reserved IPs per subnet
- default egress

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `multi-cloud/README.md`: Translating between clouds and connecting them

## Accuracy traps

1. Map concepts, not names. False friends: 'resource group' (an AWS Resource Group is a tag-based query; an Azure resource group is a lifecycle container), 'project' (a GCP project is roughly an AWS account), 'VPC' (regional in AWS, global in GCP), and Azure's 'application security group' (a grouping used inside NSG rules, not a firewall).
2. Scope table: network scope (AWS VPC regional, Azure VNet regional, GCP VPC global), subnet scope (zone, region, region) and zone naming (AWS AZ names can map differently per account, so use AZ IDs; Azure logical zones map per subscription; GCP zone names are shared). Verify all three.
3. Filtering: security groups (stateful, allow only) vs NSGs (stateful, allow and deny, priorities) vs GCP firewall rules and policies (stateful, allow and deny, priorities, targeting by tag or service account). AWS network ACLs have no direct equivalent.
4. Default internet egress differs: AWS needs an internet gateway or NAT; Azure's default outbound access is retired for new VNets (verify the date and behavior); GCP needs an external IP or Cloud NAT.
5. Identity: IAM roles and trust policies vs managed identities and federated credentials vs service accounts and Workload Identity Federation. Write 'no equivalent' where there isn't one instead of forcing a match.
6. Every row needs a documentation link per provider; mark rows you're unsure of.

## Validation

- Check that every link resolves.
- Spot-check five rows per table against current provider documentation and list which ones in the report.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-09`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-09: Multi-cloud crosswalks` is open with the package report as its description.
