# 10 - ArgoCD GitOps

## What it is

**ArgoCD** is a GitOps continuous-delivery controller for Kubernetes: it watches a Git
repo/path and continuously **syncs** the cluster to match the declared manifests. Instead of
`helm install` by hand ([08-helm.md](./08-helm.md)), you declare an **Application** and ArgoCD
applies and self-heals it.

`./scripts/k3d-up.sh` installs ArgoCD into the **`argocd`** namespace for you.

## How to start it

```bash
./scripts/k3d-up.sh                 # installs ArgoCD into namespace argocd
kubectl get pods -n argocd          # wait until all are Running

# port-forward the ArgoCD API/UI to your machine
kubectl port-forward svc/argocd-server -n argocd 8081:443

# get the initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d; echo
```

Open `https://localhost:8081` (accept the self-signed cert), log in as `admin` with that
password. CLI login:

```bash
argocd login localhost:8081 --username admin --password <pw> --insecure
```

## CLI: create / read / delete

Create an Application pointing at the in-repo Helm chart **`helm/azlab-app`**:

```bash
# create
argocd app create azlab \
  --repo https://github.com/<you>/azure-local-lab.git \
  --path helm/azlab-app \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default

# read
argocd app get azlab
argocd app list

# sync (apply the desired state) and watch
argocd app sync azlab
argocd app wait azlab --health

# delete
argocd app delete azlab
```

You can also create it declaratively by applying an `Application` manifest (kind:
`argoproj.io/v1alpha1`) — that itself is the GitOps way.

## SDK snippet (declarative Application)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: azlab
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/<you>/azure-local-lab.git
    path: helm/azlab-app
    targetRevision: main
  destination:
    server: https://kubernetes.default.svc
    namespace: default
  syncPolicy:
    automated: { prune: true, selfHeal: true }
```

`kubectl apply -f application.yaml -n argocd`. With `selfHeal`, edit a live resource with
`kubectl` and watch ArgoCD revert it.

## How to inspect

- The **ArgoCD UI** (`https://localhost:8081`) shows the app tree, sync/health status, and diffs.
- **`k9s`** on the `default` namespace to see the pods ArgoCD created.
- `argocd app get azlab` for status from the CLI.

## Gotchas

- ArgoCD needs to reach the Git repo over the network — it syncs from **Git**, not your local
  working copy. Push commits for ArgoCD to see them. For a fully local repo you'd add it as a
  repo source or run a local Git server.
- The `argocd-server` Service is `https` (port 443) — port-forward to `8081:443`, not `:80`.
- Don't confuse the ArgoCD UI port-forward (`8081`) with the app's `8080` host mapping.

## How it differs from real Azure

- The GitOps workflow is identical on AKS; the difference is the cluster underneath. On AKS
  you might use Azure DevOps/GitHub for the repo, AKS GitOps add-on (Flux) or ArgoCD, and
  workload identity for registry/secret access — none of which change the ArgoCD concepts you
  practice here.
