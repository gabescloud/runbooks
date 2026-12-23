# W1-07: Azure core: identity concepts & tooling

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-07 exactly as specified in plan/wave-1/W1-07-azure-identity-tooling.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-07 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 11 files and 2 folder READMEs |
| Linked by | Every Azure package from W2-10 on, multi-cloud identity (W5-07), CI/CD federated credentials (W4-13). |

## Mission

Write the Entra ID and Azure RBAC concepts, plus the Azure CLI, PowerShell, Cloud Shell and Resource Graph docs, that every Azure doc links to.

## Boundaries

The rest of `azure/identity-security/` (app registrations, Conditional Access, PIM, hybrid identity, Key Vault, Defender, runbooks and that folder's READMEs) is W2-10. Vendor-neutral OAuth, OIDC and SAML are W1-05.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### azure/tooling/

#### `azure/tooling/az-cli.md` (guide)

Azure CLI.

Must cover:

- login methods (device code, service principal, managed identity)
- subscription context
- --query and -o table/tsv
- az rest

#### `azure/tooling/azure-powershell.md` (guide)

Az module.

Must cover:

- Connect-AzAccount and contexts
- Microsoft Graph PowerShell replacing AzureAD/MSOnline (verify retirement dates)

#### `azure/tooling/cloud-shell.md` (guide)

Cloud Shell.

Must cover:

- storage persistence vs ephemeral sessions
- VNet-injected Cloud Shell

#### `azure/tooling/resource-graph.md` (guide)

Azure Resource Graph KQL.

Must cover:

- inventory across subscriptions
- tags
- public exposure
- orphaned resources

### azure/tooling/kql/

#### `azure/tooling/kql/orphaned-resources.kql` (KQL query)

Unattached disks, NICs, public IPs, empty resource groups.

#### `azure/tooling/kql/vms-without-backup.kql` (KQL query)

VMs not protected by a vault.

#### `azure/tooling/kql/internet-exposed-nsg-rules.kql` (KQL query)

NSG rules allowing Internet inbound.

### azure/identity-security/entra-id/

#### `azure/identity-security/entra-id/concepts.md` (guide)

Entra ID fundamentals.

Must cover:

- tenant
- users and groups (dynamic, role-assignable)
- Entra roles vs Azure RBAC are separate planes
- P1/P2 feature gating

#### `azure/identity-security/entra-id/managed-identities.md` (guide)

Managed identities.

Must cover:

- system vs user-assigned
- token endpoint
- RBAC scope
- the closest analog to an IAM role

#### `azure/identity-security/entra-id/workload-identity-federation.md` (guide)

Keyless auth from GitHub, AWS, Kubernetes.

Must cover:

- issuer/subject/audience
- azure/login with OIDC
- closest analog to an AWS trust policy

### azure/identity-security/rbac/

#### `azure/identity-security/rbac/concepts.md` (guide)

Azure RBAC.

Must cover:

- principal + role + scope
- inheritance
- Owner vs Contributor vs User Access Administrator
- control vs data actions
- deny assignments
- assignment limits

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `azure/tooling/README.md`
- `azure/tooling/kql/README.md`: Resource Graph queries

## Accuracy traps

1. Entra ID roles (directory) and Azure RBAC roles (resources) are separate planes with separate assignments. A Global Administrator has no Azure resource access by default but can elevate to User Access Administrator at root scope; explain how, how to detect it and how to remove it.
2. Managed identities on VMs get tokens from IMDS at 169.254.169.254 with the `Metadata: true` header; App Service and Functions use the IDENTITY_ENDPOINT and IDENTITY_HEADER environment variables instead (verify). System-assigned identities are deleted with their resource; user-assigned ones aren't.
3. Workload identity federation: issuer, subject and audience must match exactly, and GitHub's subject differs for branch, environment, tag and pull_request runs. There's a per-app and per-identity limit on federated credentials (verify). It's the closest analog to an AWS trust policy; say where the analogy breaks.
4. RBAC assignments take time to propagate; data-plane access (Storage, Key Vault, Service Bus) needs data roles, not Owner or Contributor; assignments inherit down from management groups.
5. Microsoft Graph PowerShell replaced the AzureAD and MSOnline modules (verify retirement status). Don't teach the retired modules.
6. Resource Graph uses a subset of KQL, pages its results (verify the limits) and lags slightly behind changes; say when to use it instead of `az resource list`.

## Validation

- Run az and PowerShell examples in a sandbox subscription and show output with placeholder IDs.
- Execute each `.kql` file in Resource Graph Explorer.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-07`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-07: Azure core: identity concepts & tooling` is open with the package report as its description.
