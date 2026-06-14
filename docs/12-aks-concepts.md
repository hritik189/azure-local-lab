# 12 - AKS Concepts: Local vs Real Azure

This is a **concept guide**, not a hands-on walkthrough. k3d ([07-k3d.md](./07-k3d.md)) gives
you a real Kubernetes API to learn on, but several AKS features only exist when a real Azure
control plane and Azure resources are involved. This doc draws that line clearly.

---

## What you CAN learn locally (k3d)

These transfer almost directly from k3d to AKS:

- **Core Kubernetes objects** — Deployments, Services, ConfigMaps, Secrets, namespaces, RBAC
  (`kubectl`, [07-k3d.md](./07-k3d.md)).
- **Helm packaging** — install/upgrade/template/lint ([08-helm.md](./08-helm.md)).
- **HorizontalPodAutoscaler** — CPU-based pod scaling 1→5 on the sample app.
- **GitOps with ArgoCD** — declarative sync/self-heal ([10-argocd-gitops.md](./10-argocd-gitops.md)).
- **Observability** — Prometheus/Grafana, PromQL ([11-observability.md](./11-observability.md)).
- **IaC against a cluster** — Terraform kubernetes/helm providers ([09-terraform-local.md](./09-terraform-local.md)).
- **Ingress basics** — a local ingress controller behaves like ingress on AKS.

---

## What REQUIRES a real Azure account (cannot be done locally)

Each item below has no faithful local equivalent for the Azure-specific part. Where a *rough*
local approximation exists, it's named; where there is none, that's stated plainly.

### Workload Identity (federated identity vs k8s ServiceAccount)

**Real Azure:** AKS Workload Identity federates a Kubernetes **ServiceAccount** with an Azure
**Managed Identity / app registration** via OIDC. Pods get Azure AD tokens to call Azure APIs
(Storage, Key Vault, etc.) with no secrets in the cluster.
**Local:** k3d has ServiceAccounts and their projected OIDC tokens, but **there is no Azure AD
to federate with** — the token has nothing to exchange for. Closest local approximation:
mounting a static credential/secret into the pod (which is exactly what Workload Identity
exists to eliminate). The federation half is real-Azure-only.

### Azure CNI (vs k3d flannel)

**Real Azure:** Azure CNI assigns pods **real VNet IP addresses**, enabling VNet integration,
network policies via Azure, and direct connectivity to other Azure resources. (Azure CNI
Overlay is a middle-ground.)
**Local:** k3d/k3s use **flannel** — a simple overlay with an internal pod CIDR. You can learn
pod networking and even `NetworkPolicy` (with a policy-capable CNI), but **VNet integration and
real IP addressing do not exist locally**. No true equivalent.

### Application Gateway Ingress Controller (AGIC)

**Real Azure:** AGIC programs an **Azure Application Gateway** (a managed L7 load balancer with
WAF, TLS offload, autoscaling) from Kubernetes Ingress resources.
**Local:** you can run a local ingress controller (Traefik/NGINX) to learn the **Ingress
resource shape** and routing rules. But the Application Gateway itself — the managed Azure L7
appliance AGIC drives — **cannot be created locally**. The Ingress concepts transfer; the
backing appliance does not.

### Key Vault CSI driver (Secrets Store)

**Real Azure:** the Secrets Store CSI driver + Azure Key Vault provider mounts **real Key Vault
secrets** into pods as files/env, authenticated by Workload Identity.
**Local:** see [04-keyvault.md](./04-keyvault.md) — there's no faithful Key Vault emulator, so
you can install the CSI driver mechanics but **have no real vault to pull from**. Closest local
approximation: native Kubernetes `Secret` objects mounted as volumes (same mount pattern,
different/missing backing store and identity). The Azure-backed half is real-only.

### Azure-backed node pools + cluster autoscaler

**Real Azure:** AKS node pools are backed by **VM Scale Sets**; the **cluster autoscaler** adds
/removes real VMs when pods can't be scheduled, and you can have multiple pools (spot, GPU,
system vs user).
**Local:** k3d can add "nodes" as extra Docker containers manually (`k3d node create`), so you
can simulate multi-node scheduling. But there is **no cloud autoscaler provisioning real VMs**,
no VM SKUs, no spot/GPU pools. The HPA (pod scaling) works locally; **node** autoscaling is
real-only.

### The `az aks create/upgrade` lifecycle

**Real Azure:** `az aks create`, `az aks upgrade`, `az aks nodepool add/upgrade`, and
`az aks get-credentials` manage the **Azure-managed control plane**, Kubernetes version
upgrades, and node images — all backed by your subscription.
**Local:** `k3d cluster create/delete` is the analog for spinning a cluster up and down, and
you control the k3s version. But the **managed control plane, in-place Kubernetes upgrades, and
node-image lifecycle that `az aks` performs are real-Azure-only**. You practice the cluster
*usage*, not the Azure-managed *operations*.

---

## Summary mapping

| AKS feature | Local approximation | Azure-only part |
|-------------|---------------------|-----------------|
| Workload Identity | static secret in pod | OIDC federation with Azure AD |
| Azure CNI | flannel overlay | VNet IPs / VNet integration |
| AGIC | local NGINX/Traefik ingress | Application Gateway appliance |
| Key Vault CSI | k8s Secret as volume | real Key Vault + identity |
| Node pools + autoscaler | manual `k3d node create` | VMSS-backed nodes, cluster autoscaler |
| `az aks` lifecycle | `k3d cluster create/delete` | managed control plane, upgrades |

Use the local pieces to build muscle memory on Kubernetes itself; treat the right-hand column
as "read about it / try in a real subscription when you have one."
