# IT Master Repo: work plan

59 work packages in 5 waves cover all 905 files and 247 READMEs in `OUTLINE.md`. Every file belongs to exactly one package.

## Before you start (once)

1. Done: `CLAUDE.md`, `OUTLINE.md`, `.gitignore` and `plan/` are in place in this repository.
2. Install Claude Code, the GitHub CLI (run `gh auth login` so agents can open PRs) and the wave 1 validators wherever agents run: `shellcheck`, PowerShell 7 with PSScriptAnalyzer (plus Windows PowerShell 5.1 if you have a Windows machine), and Python 3 with `ruff`. Later waves add `terraform`, `tflint`, `cfn-lint`, `kubeconform`, `yamllint` and the Bicep CLI.
3. Give agents sandbox cloud access for validation, read-only by default: an AWS account where they can call `access-analyzer:ValidatePolicy` (needed from W1-06 on) and an Azure subscription for CLI and Resource Graph examples (from W1-07 on). Never point agents at client environments: Claude Code can use any credential your user account can, so run agents under an account that holds only sandbox credentials.

## Running a package

1. Start one Claude Code session per package, each in its own git worktree. In the desktop app every new session gets one automatically; in a terminal, run `claude --worktree <ID>`. Never run two sessions in the same folder: they share one checkout, so one session's branch switch changes the files under the other. Paste the kickoff prompt from the package brief.
2. The agent works on branch `wp/<ID>` and opens one PR with its package report.
3. Review in a separate session. Git won't check out a branch that another worktree still holds, so start the reviewer from the PR: `claude --worktree "#<PR number>"` checks the PR out into its own worktree. Prompt: `Review PR #<number> (<ID>) against its brief in plan/ and CLAUDE.md, using the review checklist in plan/work-plan.md. List problems for the author to fix. If it passes, set status: reviewed on every file and push the commit to the PR branch with git push origin HEAD:wp/<ID>.`
4. Merge when the reviewer passes it, then remove leftover worktrees (`git worktree list`, `git worktree remove <path>`).
5. Briefs for later waves follow the wave 1 pattern. Write each wave's briefs while the previous wave is in review.

## Scheduling

- Waves are the default order, not hard gates. A package can start as soon as everything in its **Depends on** column has merged.
- W2-13, W2-15, W2-16 depend on nothing, and W2-01, W2-02, W2-03, W2-04, W2-05, W2-06, W2-07, W2-08, W2-09, W2-10, W2-11, W2-12, W2-14, W3-01, W3-02, W3-03, W3-04, W3-05, W3-06, W3-07, W3-12, W4-07, W5-01 depend only on wave 1, so spare agents can pull them forward.
- Agents link to files from later packages by path and don't re-explain them, so a missing link target is expected, not a blocker.
- Shared files (top-level READMEs, the crosswalks, `windows/registry/tweaks-index.md`) are edited only by their owner. Other agents leave notes in their package report, and W5-09 reconciles them.

## Wave 1: Foundations

Concepts and standards that everything else links to. Nothing here depends on anything else.

9 packages, 111 files, 27 READMEs.

| ID | Package | Scope | Files / READMEs | Depends on |
|---|---|---|---|---|
| W1-01 | [Bash & data formats](wave-1/W1-01-bash-data-formats.md) | `scripting/README.md`, `scripting/bash/`, `scripting/data-formats/` | 8 / 4 | nothing |
| W1-02 | [PowerShell & Python](wave-1/W1-02-powershell-python.md) | `scripting/powershell/`, `scripting/python/` | 11 / 2 | nothing |
| W1-03 | [Networking fundamentals & DNS](wave-1/W1-03-networking-fundamentals-dns.md) | `networking/fundamentals/`, `networking/dns/` | 13 / 2 | nothing |
| W1-04 | [Routing, VPN, HTTP & network troubleshooting](wave-1/W1-04-routing-vpn-http-troubleshooting.md) | `networking/` (except `dns/`, `fundamentals/`) | 19 / 6 | nothing |
| W1-05 | [Identity, PKI & secrets](wave-1/W1-05-identity-pki-secrets.md) | `security/README.md`, `security/identity-and-access/`, `security/pki-and-certificates/`, `security/secrets-management/` | 18 / 6 | nothing |
| W1-06 | [AWS core: IAM concepts, tooling & policy validator](wave-1/W1-06-aws-iam-concepts-tooling.md) | `aws/tooling/`, `aws/security-identity/iam/concepts/`, `aws/security-identity/iam/scripts/validate_policies.py` | 17 / 2 | nothing |
| W1-07 | [Azure core: identity concepts & tooling](wave-1/W1-07-azure-identity-tooling.md) | `azure/tooling/`, `azure/identity-security/entra-id/concepts.md`, `azure/identity-security/entra-id/managed-identities.md`, `azure/identity-security/entra-id/workload-identity-federation.md`, `azure/identity-security/rbac/concepts.md` | 11 / 2 | nothing |
| W1-08 | [OS fundamentals](wave-1/W1-08-os-fundamentals.md) | `linux/distro-differences.md`, `linux/fundamentals/`, `windows/fundamentals/` | 11 / 2 | nothing |
| W1-09 | [Multi-cloud crosswalks](wave-1/W1-09-multi-cloud-crosswalks.md) | `multi-cloud/README.md`, `multi-cloud/service-crosswalk.md`, `multi-cloud/identity-crosswalk.md`, `multi-cloud/networking-crosswalk.md`; first draft; W5-09 refreshes it | 3 / 1 | nothing |

## Wave 2: Cloud cores & platform concepts

AWS and Azure foundations, identity, networking, compute and storage, plus the vendor-neutral concept docs that waves 3 and 4 build on.

16 packages, 280 files, 81 READMEs.

| ID | Package | Scope | Files / READMEs | Depends on |
|---|---|---|---|---|
| W2-01 | AWS foundations & org guardrails | `aws/README.md`, `aws/foundations/` | 26 / 8 | W1-05, W1-06 |
| W2-02 | AWS IAM in practice | `aws/security-identity/iam/` (except `concepts/`, `scripts/validate_policies.py`) | 33 / 9 | W1-01, W1-05, W1-06 |
| W2-03 | AWS Identity Center, KMS, secrets & ACM | `aws/security-identity/` (except `iam/`, `security-services/`) | 15 / 7 | W1-05, W1-06 |
| W2-04 | AWS security services | `aws/security-identity/security-services/` | 12 / 3 | W1-06 |
| W2-05 | AWS VPC, Route 53 & Network Firewall | `aws/networking/` (except `connectivity/`, `edge/`, `load-balancing/`) | 16 / 5 | W1-03, W1-04, W1-06 |
| W2-06 | AWS connectivity, load balancing & edge | `aws/networking/connectivity/`, `aws/networking/load-balancing/`, `aws/networking/edge/` | 21 / 5 | W1-03, W1-04, W1-05, W1-06 |
| W2-07 | AWS EC2 | `aws/compute/README.md`, `aws/compute/ec2/` | 22 / 5 | W1-01, W1-03, W1-06, W1-08 |
| W2-08 | AWS Lambda | `aws/compute/lambda/` | 19 / 8 | W1-02, W1-06 |
| W2-09 | AWS storage | `aws/storage/` | 23 / 5 | W1-05, W1-06 |
| W2-10 | Azure foundations & identity | `azure/README.md`, `azure/foundations/`, `azure/identity-security/` (except `entra-id/concepts.md`, `entra-id/managed-identities.md`, `entra-id/workload-identity-federation.md`, `rbac/concepts.md`) | 26 / 10 | W1-05, W1-07, W1-09 |
| W2-11 | Azure networking | `azure/networking/` | 11 / 2 | W1-03, W1-04, W1-07, W1-09 |
| W2-12 | Azure compute & storage | `azure/compute/`, `azure/storage/` | 12 / 3 | W1-07, W1-08, W1-09 |
| W2-13 | Database fundamentals & other engines | `databases/README.md`, `databases/fundamentals/`, `databases/oracle-for-migrations.md`, `databases/redis-and-valkey.md`, `databases/mongodb.md` | 10 / 2 | nothing |
| W2-14 | Docker | `containers/README.md`, `containers/docker/` | 10 / 3 | W1-08 |
| W2-15 | IaC principles & Terraform concepts | `iac/README.md`, `iac/choosing-a-tool.md`, `iac/principles.md`, `iac/terraform/README.md`, `iac/terraform/concepts/`, `iac/terraform/standards/` | 13 / 4 | nothing |
| W2-16 | Observability | `observability/` | 11 / 2 | nothing |

## Wave 3: OS administration & platform engines

Linux and Windows administration, database engines, Kubernetes, Terraform operations and workstation tooling. Most of it needs only wave 1.

12 packages, 225 files, 58 READMEs.

| ID | Package | Scope | Files / READMEs | Depends on |
|---|---|---|---|---|
| W3-01 | Linux: boot, services, access & packages | `linux/boot-and-services/`, `linux/users-and-access/`, `linux/packages-and-updates/`, `linux/logging/` | 24 / 8 | W1-01, W1-05, W1-08 |
| W3-02 | Linux: storage, networking & performance | `linux/storage/`, `linux/networking/`, `linux/performance/`, `linux/troubleshooting/` | 25 / 6 | W1-03, W1-08 |
| W3-03 | Linux: security, web, cloud & scripts | `linux/README.md`, `linux/security/`, `linux/web-servers/`, `linux/cloud-specifics/`, `linux/scripts/` | 18 / 7 | W1-01, W1-05, W1-08 |
| W3-04 | Active Directory | `windows/active-directory/` | 21 / 3 | W1-02, W1-05, W1-08 |
| W3-05 | Windows: Group Policy, registry, security & DNS/DHCP | `windows/group-policy/`, `windows/registry/`, `windows/security/`, `windows/dns-dhcp/` | 21 / 8 | W1-02, W1-03, W1-08 |
| W3-06 | Windows: networking, storage, patching & event logs | `windows/networking/`, `windows/storage/`, `windows/updates-and-patching/`, `windows/event-logs/` | 21 / 7 | W1-02, W1-03, W1-08 |
| W3-07 | Windows: troubleshooting, roles, cloud & scripts | `windows/README.md`, `windows/endpoint-management.md`, `windows/troubleshooting/`, `windows/roles/`, `windows/cloud-specifics/`, `windows/scripts/` | 17 / 5 | W1-02, W1-08 |
| W3-08 | MySQL & PostgreSQL | `databases/mysql/`, `databases/postgresql/` | 23 / 4 | W2-13 |
| W3-09 | SQL Server | `databases/sql-server/` | 11 / 2 | W1-02, W2-13 |
| W3-10 | Kubernetes | `containers/kubernetes/` | 23 / 3 | W1-03, W2-14 |
| W3-11 | Terraform operations | `iac/terraform/backends/`, `iac/terraform/runbooks/`, `iac/terraform/ci-pipeline-pattern.md` | 13 / 3 | W2-02, W2-09, W2-15 |
| W3-12 | Engineer tooling | `tooling/` | 8 / 2 | W1-01 |

## Wave 4: Managed services & automation

Managed databases and containers, cloud operations and cost, GCP, reusable IaC, configuration management and CI/CD.

13 packages, 194 files, 56 READMEs.

| ID | Package | Scope | Files / READMEs | Depends on |
|---|---|---|---|---|
| W4-01 | Managed databases & database runbooks | `aws/databases/`, `azure/databases/`, `databases/runbooks/` | 14 / 4 | W2-05, W2-12, W3-08, W3-09 |
| W4-02 | Managed containers (ECS, EKS, AKS) | `aws/containers/`, `azure/containers/`, `containers/managed-kubernetes-compared.md` | 9 / 3 | W2-02, W2-05, W2-10, W3-10 |
| W4-03 | AWS CloudWatch & Systems Manager | `aws/management-governance/` | 20 / 5 | W2-07, W2-16, W3-01, W3-06 |
| W4-04 | AWS integration, resilience & AI | `aws/integration/`, `aws/resilience/`, `aws/ai-ml.md` | 12 / 3 | W2-05, W2-08, W2-09 |
| W4-05 | Azure monitoring, integration & AI | `azure/integration-and-monitoring/`, `azure/ai-services.md` | 9 / 2 | W2-10, W2-12, W2-16 |
| W4-06 | Cost & FinOps | `aws/cost/`, `azure/cost/`, `finops/` | 16 / 4 | W2-01, W2-10 |
| W4-07 | GCP | `gcp/` | 7 / 1 | W1-03, W1-05, W1-09 |
| W4-08 | Terraform modules: AWS network & compute | `iac/terraform/modules/README.md`, `iac/terraform/modules/aws-vpc/`, `iac/terraform/modules/aws-ec2-instance/`, `iac/terraform/modules/aws-alb/`, `iac/terraform/modules/aws-lambda/` | 16 / 5 | W2-05, W2-06, W2-07, W2-08, W2-15 |
| W4-09 | Terraform modules: AWS security & data, live example | `iac/terraform/modules/aws-iam-role/`, `iac/terraform/modules/aws-github-oidc/`, `iac/terraform/modules/aws-s3-bucket/`, `iac/terraform/modules/aws-kms-key/`, `iac/terraform/modules/aws-rds/`, `iac/terraform/modules/aws-org-policies/`, `iac/terraform/live-example/` | 30 / 9 | W2-01, W2-02, W2-03, W2-09, W2-15, W4-08 |
| W4-10 | Terraform modules: Azure | `iac/terraform/modules/azure-vnet/`, `iac/terraform/modules/azure-vm/`, `iac/terraform/modules/azure-storage-account/` | 12 / 3 | W2-10, W2-11, W2-12, W2-15 |
| W4-11 | CloudFormation, CDK, Bicep, Packer & policy-as-code | `iac/cloudformation/`, `iac/cdk.md`, `iac/bicep/`, `iac/packer/`, `iac/policy-as-code/` | 19 / 7 | W2-02, W2-05, W2-11, W2-15, W3-03, W3-07 |
| W4-12 | Configuration management | `config-management/` | 18 / 7 | W1-02, W3-03, W3-05 |
| W4-13 | CI/CD | `ci-cd/` | 12 / 3 | W2-02, W2-10, W2-14, W2-15, W3-11 |

## Wave 5: Practice & synthesis

Security operations, operations, migrations, architecture and triage, which route into everything above, then a final integration pass.

9 packages, 95 files, 25 READMEs.

| ID | Package | Scope | Files / READMEs | Depends on |
|---|---|---|---|---|
| W5-01 | Security governance | `security/frameworks-and-compliance/`, `security/vulnerability-management/`, `security/threat-modeling.md`, `security/zero-trust.md` | 10 / 2 | W1-05 |
| W5-02 | Detection & incident response | `security/detection/`, `security/incident-response/` | 11 / 3 | W2-02, W2-04, W2-10, W3-04 |
| W5-03 | Operations | `operations/` | 19 / 7 | W2-01, W2-09, W2-10, W2-16, W3-04 |
| W5-04 | Migration strategy & discovery | `migrations/README.md`, `migrations/strategy/`, `migrations/discovery/` | 9 / 4 | W2-01, W2-10 |
| W5-05 | Migration execution & AWS migration tooling | `migrations/execution/`, `migrations/runbooks/`, `aws/migration-transfer/` | 15 / 3 | W2-05, W2-07, W2-09, W4-01, W5-04 |
| W5-06 | Architecture | `architecture/` | 13 / 3 | W2-05, W2-06, W2-07, W2-08, W2-09, W2-11, W4-04 |
| W5-07 | Multi-cloud connectivity & identity | `multi-cloud/cross-cloud-connectivity.md`, `multi-cloud/cross-cloud-workload-identity.md`, `multi-cloud/runbooks/` | 4 / 1 | W1-09, W2-02, W2-06, W2-10, W2-11, W4-07 |
| W5-08 | Triage | `triage/`; decision trees that route into runbooks, so it goes last | 14 / 1 | all of waves 2-4 |
| W5-09 | Integration pass | `README.md`; repo root README, plus a repo-wide pass: refresh top-level README contents, reconcile `windows/registry/tweaks-index.md`, refresh the crosswalks, check every link | 0 / 1 | everything else |

## Review checklist

- Every file in the brief exists at its exact path, and nothing else was added.
- Front matter is complete, `type` matches the brief, and every section of the type's skeleton is present and filled.
- Every must-cover item in the brief is addressed.
- Sources are official documentation; every number, limit and date has one; `(verify)` items were actually checked.
- Validators ran and passed, or the failures are listed in the package report.
- No real data; placeholders follow `CLAUDE.md`.
- Procedures are safe: pre-checks, a dry-run or `-WhatIf` path, and a rollback.
- Links are relative and point at paths in `OUTLINE.md`; nothing duplicates a topic another package owns.
