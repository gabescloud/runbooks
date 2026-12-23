# Kubernetes

[All pages](README.md)

## Where am I

### Which cluster and namespace

🟩 **Read-only check** · Cluster · bash

```bash
kubectl config get-contexts
kubectl config current-context
```

Expect: The cluster you meant. If it's wrong, stop.

### Switch cluster or namespace

🟧 **Change** · Your machine · bash

```bash
kubectl config use-context my-cluster
kubectl config set-context --current --namespace my-app
```

### Connect to a cloud cluster

🟧 **Change** · Your machine · bash

```bash
aws eks update-kubeconfig --name my-cluster --region us-east-1
az aks get-credentials --resource-group my-rg --name my-cluster
```

## What's broken

### Pods that aren't running

🟩 **Read-only check** · Cluster · bash

```bash
kubectl get pods -A --field-selector=status.phase!=Running,status.phase!=Succeeded
```

> A crash-looping pod can still count as Running. Check the RESTARTS column in `kubectl get pods -A` too.

### Why is this pod stuck

🟩 **Read-only check** · Cluster · bash

```bash
kubectl describe pod my-pod
kubectl logs my-pod --previous
kubectl get events --sort-by=.lastTimestamp | tail -20
```

> `Pending`: no room, or no matching node. `ImagePullBackOff`: wrong image name, or no registry access. `CrashLoopBackOff`: the app is exiting, so read the previous log. `OOMKilled`: raise the memory limit.

### Follow logs from a whole deployment

🟩 **Read-only check** · Cluster · bash

```bash
kubectl logs -f deployment/my-app --all-containers --tail 50
```

### Why doesn't the service answer

🟩 **Read-only check** · Cluster · bash

```bash
kubectl get endpointslices -l kubernetes.io/service-name=my-service
kubectl get pods --show-labels
```

> No endpoints means that the service's selector doesn't match the pod labels, or the pods aren't ready.

### Node health and usage

🟩 **Read-only check** · Cluster · bash

```bash
kubectl get nodes -o wide
kubectl top nodes
kubectl top pods -A --sort-by=memory
```

> `top` needs metrics-server.

## Get in

### Open a shell, or reach a port

🟧 **Change** · Cluster · bash

```bash
kubectl exec -it my-pod -- sh
kubectl port-forward service/my-service 8080:80
```

### Debug a pod that has no shell

🟧 **Change** · Cluster · bash

```bash
kubectl debug -it my-pod --image=busybox --target=my-container
```

## Change

### Preview a change

🟪 **Test** · Cluster · bash

```bash
kubectl diff -f app.yaml
```

### Apply it and watch

🟧 **Change** · Cluster · bash

```bash
kubectl apply -f app.yaml
kubectl rollout status deployment/my-app
```

### Roll back

🟥 **Rollback** · Cluster · bash

```bash
kubectl rollout undo deployment/my-app
```

### Restart or scale

🟧 **Change** · Cluster · bash

```bash
kubectl rollout restart deployment/my-app
kubectl scale deployment/my-app --replicas=3
```

### Empty a node for maintenance

🟧 **Change** · Cluster · bash

```bash
kubectl drain my-node --ignore-daemonsets --delete-emptydir-data
```

> `--delete-emptydir-data` deletes what those pods kept in temporary volumes.

### Put it back

🟥 **Rollback** · Cluster · bash

```bash
kubectl uncordon my-node
```

### Can I do that

🟩 **Read-only check** · Cluster · bash

```bash
kubectl auth can-i delete pods -n my-app
```

### Read a secret

🟩 **Read-only check** · Cluster · bash

```bash
kubectl get secret my-secret -o jsonpath='{.data.password}' | base64 -d
```

> It prints the secret on your screen. Don't run it while sharing.

---

_Status: draft, 2026-12-22. Options accepted by kubectl 1.31. Not run against a cluster._
