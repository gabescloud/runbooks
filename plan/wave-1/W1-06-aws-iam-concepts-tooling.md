# W1-06: AWS core: IAM concepts, tooling & policy validator

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-06 exactly as specified in plan/wave-1/W1-06-aws-iam-concepts-tooling.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-06 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 17 files and 2 folder READMEs |
| Linked by | Every AWS package from W2-01 on, the Terraform IAM modules (W4-09) and CI/CD (W4-13). |

## Mission

Write the IAM concepts every AWS policy, runbook and troubleshooting doc depends on, the CLI, SDK and CloudShell docs every AWS `cli.md` links to, and `validate_policies.py`, which every later policy package uses to lint its JSON.

## Boundaries

IAM policy files, runbooks and troubleshooting are W2-02; Identity Center and KMS are W2-03. Follow the Python standards in `scripting/python/standards.md` (W1-02) even if that file isn't merged yet.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### aws/tooling/

#### `aws/tooling/cli-setup-and-profiles.md` (guide)

AWS CLI v2 setup.

Must cover:

- config vs credentials files
- named profiles
- credential precedence order
- region resolution
- aws configure sso and sso-session sections
- role-chaining profiles

#### `aws/tooling/cli-query-and-output.md` (guide)

Filtering and formatting.

Must cover:

- --query JMESPath (projections, filters, functions)
- --filters server-side vs --query client-side
- output formats
- pagination flags
- handing off to jq

#### `aws/tooling/cli-cookbook.md` (reference)

Daily cross-service one-liners.

Must cover:

- sts get-caller-identity
- loop every region
- find resources by tag
- wait commands
- --dry-run where supported

#### `aws/tooling/cloudshell.md` (guide)

AWS CloudShell.

Must cover:

- what persists and for how long (verify limits)
- preinstalled tools
- inherits console credentials
- VPC environments
- file upload/download
- when to prefer a local CLI

#### `aws/tooling/sdk-boto3.md` (guide)

boto3 patterns.

Must cover:

- session vs client vs resource
- credential chain
- paginators and waiters
- retry modes
- assume-role sessions
- botocore error handling

#### `aws/tooling/aws-tools-for-powershell.md` (guide)

AWS.Tools modules.

Must cover:

- modular install
- profiles and SSO
- cmdlet naming
- pipeline use

#### `aws/tooling/console-productivity.md` (guide)

Console tips.

Must cover:

- multi-session (several accounts at once)
- unified search
- Resource Explorer
- launching CloudShell

### aws/security-identity/iam/concepts/

#### `aws/security-identity/iam/concepts/policy-evaluation-logic.md` (guide)

How AWS decides allow or deny.

Must cover:

- implicit deny default
- explicit deny wins
- SCP/RCP, resource, identity, boundary, session layers
- cross-account needs both sides
- worked examples

#### `aws/security-identity/iam/concepts/policy-types.md` (guide)

Every policy type and where it attaches.

Must cover:

- identity, resource, boundaries, SCP, RCP, session, ACLs, endpoint policies
- size limits (verify)

#### `aws/security-identity/iam/concepts/policy-grammar.md` (guide)

JSON policy language.

Must cover:

- Effect/Action/NotAction/Resource/Principal/Condition
- policy variables
- ForAllValues/ForAnyValue and the empty-set trap
- IfExists operators

#### `aws/security-identity/iam/concepts/condition-keys-cookbook.md` (reference)

High-value condition keys.

Must cover:

- aws:PrincipalOrgID, PrincipalArn, SourceIp vs VpcSourceIp, SourceVpce, SecureTransport, RequestedRegion, MultiFactorAuthPresent, CalledVia, ResourceTag/RequestTag/TagKeys, SourceArn/SourceAccount
- keys absent in some contexts

#### `aws/security-identity/iam/concepts/roles-and-sts.md` (guide)

Roles and sessions.

Must cover:

- AssumeRole vs WithWebIdentity vs WithSAML
- session duration and the 1-hour role-chaining cap
- session tags and source identity
- revoking sessions with aws:TokenIssueTime
- GetCallerIdentity cannot be denied

#### `aws/security-identity/iam/concepts/trust-policies.md` (guide)

The trust half of a role.

Must cover:

- trust policy = resource policy on the role
- principal types
- confused deputy and sts:ExternalId
- SourceArn/SourceAccount for service principals
- OIDC sub/aud scoping
- what trusting an account root really delegates

#### `aws/security-identity/iam/concepts/abac.md` (guide)

Attribute-based access control.

Must cover:

- tag conditions
- session tags from the IdP
- stopping users from editing their own tags

#### `aws/security-identity/iam/concepts/identity-choices.md` (guide)

Users vs roles vs Identity Center vs Roles Anywhere.

Must cover:

- humans via Identity Center
- workloads via roles (instance profile, task role, IRSA/Pod Identity, OIDC)
- IAM users only as documented exceptions

#### `aws/security-identity/iam/concepts/permission-boundaries.md` (guide)

Delegated administration.

Must cover:

- boundary caps max permissions
- self-service role creation
- requiring iam:PermissionsBoundary on CreateRole

### aws/security-identity/iam/scripts/

#### `aws/security-identity/iam/scripts/validate_policies.py` (Python)

Lint every JSON policy in this repo with Access Analyzer ValidatePolicy.

Must cover:

- folder to policyType mapping
- trust policies use AWS::IAM::AssumeRolePolicyDocument resource type
- fail on ERROR and SECURITY_WARNING (verify RCP support)

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `aws/tooling/README.md`: How you talk to AWS: CLI, CloudShell, SDKs, PowerShell
- `aws/security-identity/iam/concepts/README.md`

## Accuracy traps

1. Evaluation logic: an explicit deny anywhere wins. Within one account an allow in either an identity-based or a resource-based policy is enough, except that role trust policies and KMS key policies must allow the principal themselves; cross-account access needs an allow on both sides. How resource-based policies interact with permissions boundaries and session policies differs for IAM user ARNs, role ARNs and role session ARNs: take it from AWS's policy evaluation logic page, not from memory.
2. SCPs and RCPs never grant anything and don't apply to the management account; SCPs don't restrict service-linked roles. RCPs cover a limited, growing list of services (verify).
3. Some condition keys are missing in some requests: `aws:SourceIp` isn't present when a request arrives through a VPC endpoint (use `aws:SourceVpce` or `aws:VpcSourceIp`); `aws:MultiFactorAuthPresent` is absent for long-term access keys, so `Bool` and `BoolIfExists` give different results; `ForAllValues` on a missing or empty key evaluates to true.
4. A principal of `arn:aws:iam::111122223333:root` trusts the whole account (its IAM policies decide who), not the root user. Role chaining caps sessions at one hour. `sts:GetCallerIdentity` works even under an explicit deny.
5. CLI: credential provider precedence (verify the current order); `--query` is client-side JMESPath while `--filters` runs server-side; v2's pager breaks scripts (`--no-cli-pager` or `AWS_PAGER=""`); SSO profiles should use `sso-session` sections.
6. CloudShell has per-region persistent storage with a size limit and deletion after a period of inactivity (verify both), and it runs as the console identity.
7. `validate_policies.py` maps folders to Access Analyzer ValidatePolicy types (verify): `aws/foundations/policies/scp/` SERVICE_CONTROL_POLICY; `.../rcp/` RESOURCE_CONTROL_POLICY; `iam/policies/identity-based/`, `iam/policies/permission-boundaries/` and Lambda `execution-policy.json` files IDENTITY_POLICY; `iam/policies/trust/` RESOURCE_POLICY with resource type AWS::IAM::AssumeRolePolicyDocument; `iam/policies/resource-based/` and `kms/policies/` RESOURCE_POLICY; `storage/s3/policies/bucket-policy-*.json` RESOURCE_POLICY with AWS::S3::Bucket. Skip tag policies, backup policies and `lifecycle-baseline.json` (not IAM syntax) and report them as skipped, not passed. Scan only those folders, exit non-zero on ERROR and SECURITY_WARNING findings, and print a summary. It needs credentials for any AWS account; document the one permission it requires.

## Validation

- `ruff check` and `python -m py_compile` on the script; run it in a sandbox account against known-good and deliberately broken sample policies kept outside the repo.
- Run every CLI example with a read-only profile and show output with placeholder IDs.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-06`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-06: AWS core: IAM concepts, tooling & policy validator` is open with the package report as its description.
