---
title: "yq cookbook"
type: reference
status: draft
summary: "Reading and editing YAML in place with yq, including multi-document Kubernetes manifests."
tags: [scripting, yaml, kubernetes]
applies_to: ["mikefarah/yq v4 (tested on v4.55.1)"]
last_verified: 2026-12-22
sources:
  - https://mikefarah.gitbook.io/yq/
  - https://github.com/mikefarah/yq
owner: W1-01
---

# yq cookbook

**This repo uses mikefarah/yq version 4**, a single Go binary. A different tool with the same name, `kislyuk/yq`, is a Python wrapper around jq with different syntax. Check which one you have:

```bash
yq --version
```

```text
yq (https://github.com/mikefarah/yq/) version v4.55.1
```

If the output doesn't name `mikefarah`, the commands below won't work. Some Linux distributions package the Python one as `yq`, so install from the project's releases page or with `brew install yq`.

The examples edit this `deploy.yaml`, which holds two documents:

```yaml
# Managed by the platform team
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 2
  template:
    spec:
      containers:
        - name: app
          image: registry.example.com/app:1.4.0
          env:
            - name: LOG_LEVEL
              value: info
        - name: proxy
          image: registry.example.com/proxy:2.0.1
---
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  type: ClusterIP
```

## Quick reference

| Task | Command |
|---|---|
| Read a value | `yq '.metadata.name' f.yaml` |
| Edit in place | `yq -i '.a.b = "x"' f.yaml` |
| Pick one document | `yq 'select(.kind == "Service")' f.yaml` |
| Delete a key | `yq -i 'del(.a.b)' f.yaml` |
| Append to a list | `yq -i '.list += ["x"]' f.yaml` |
| Use a shell variable | `V=x yq -i '.a = strenv(V)' f.yaml` |
| YAML to JSON | `yq -o=json f.yaml` |
| JSON to YAML | `yq -p=json -o=yaml f.json` |
| Merge a file over another | `yq '. *= load("over.yaml")' base.yaml` |
| Fail if a value is missing | `yq -e '.a.b' f.yaml` |

## Examples

**List every object in a manifest.** `-N` drops the `---` separators.

```bash
yq -N '.kind + "/" + .metadata.name' deploy.yaml
```

```text
Deployment/web
Service/web
```

**Scale the Deployment only.** The parentheses matter: they choose what gets assigned.

```bash
yq -i '(select(.kind == "Deployment") | .spec.replicas) = 3' deploy.yaml
```

**Change one container's image**

```bash
TAG=1.5.0 yq -i '(select(.kind == "Deployment")
  | .spec.template.spec.containers[] | select(.name == "app") | .image)
  = "registry.example.com/app:" + strenv(TAG)' deploy.yaml
```

**Add an environment variable to one container**

```bash
yq -i '(select(.kind == "Deployment")
  | .spec.template.spec.containers[] | select(.name == "app") | .env)
  += {"name": "REGION", "value": "us-east-1"}' deploy.yaml
```

**Label every object**

```bash
yq -i '.metadata.labels.team = "platform"' deploy.yaml
```

After those four edits, the Deployment is:

```yaml
# Managed by the platform team
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    team: platform
spec:
  replicas: 3
  template:
    spec:
      containers:
        - name: app
          image: registry.example.com/app:1.5.0
          env:
            - name: LOG_LEVEL
              value: info
            - name: REGION
              value: us-east-1
        - name: proxy
          image: registry.example.com/proxy:2.0.1
```

**Count the documents in a file.** `ea` (eval-all) loads them all at once.

```bash
yq ea '[.] | length' deploy.yaml
```

```text
2
```

## Gotchas

- **An expression runs on every document.** `yq -i '.spec.replicas = 3' deploy.yaml` also adds `replicas: 3` to the Service, which has no such field. Always `select` first in a multi-document file.
- **`env()` parses the value and `strenv()` doesn't.** With `V=007`, `env(V)` writes `007`, which other tools may read as the number 7, and `strenv(V)` writes `"007"`. Use `strenv` for versions, account IDs and anything with leading zeros.
- **Unquoted `yes`, `no` and `on` depend on the parser.** yq reads `on: yes` as strings, but a YAML 1.1 parser reads them as booleans. Quote them.
- **`-i` has no undo.** Commit first, or preview the change with `diff f.yaml <(yq 'EXPR' f.yaml)`.
- **Review the diff.** yq keeps comments, but it can change blank lines and indentation.
- **jq habits don't all transfer.** The syntax is similar, but not every jq function exists in yq.

## Related

- [jq cookbook](jq-cookbook.md)
- [kubectl cookbook](../../containers/kubernetes/kubectl-cookbook.md)
- [Helm and Kustomize](../../containers/kubernetes/helm-and-kustomize.md): use these for per-environment changes, not a chain of yq edits
