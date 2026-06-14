# 08 - Deploy the Helm chart `azlab-app`

## What it is

**Helm** packages Kubernetes manifests into reusable charts. This lab ships
**`helm/azlab-app`**, a chart with a **Deployment + Service + HPA**:

- Image `nginxinc/nginx-unprivileged` listening on **8080**.
- Service maps **80 → 8080**.
- **HPA** (HorizontalPodAutoscaler) scales **1–5** replicas based on CPU.

Combined with the k3d `8080:80` host mapping ([07-k3d.md](./07-k3d.md)), the app is reachable
at `http://localhost:8080`.

## How to start it

```bash
./scripts/k3d-up.sh           # need a running cluster first
helm install azlab helm/azlab-app
kubectl get deploy,svc,hpa
curl http://localhost:8080
```

## CLI: create / read / delete

```bash
# create / install
helm install azlab helm/azlab-app

# read / inspect releases
helm list
helm get manifest azlab
helm status azlab

# upgrade (e.g. change replica count or values)
helm upgrade azlab helm/azlab-app --set replicaCount=2

# delete
helm uninstall azlab
```

## SDK snippet (render + validate before applying)

```bash
# Render templates without installing (great for review)
helm template azlab helm/azlab-app

# Lint the chart
helm lint helm/azlab-app

# Validate the rendered manifests against the Kubernetes schema
helm template azlab helm/azlab-app | kubeconform -strict -summary
```

`kubeconform` (installed in the environment) checks the YAML conforms to Kubernetes API
schemas before you ever touch the cluster.

## How to inspect

- **`k9s`** — watch the Deployment's pods come up; press `l` for logs.
- Watch the **HPA** react to load:

```bash
kubectl get hpa azlab-app --watch
# generate CPU load against the service to see it scale 1 -> up to 5
```

- `kubectl describe hpa azlab-app` shows current vs target CPU and scaling events.

## Gotchas

- The HPA needs the **metrics-server** to read CPU; k3s bundles it, but if `kubectl top pods`
  returns no metrics the HPA stays at `<unknown>` and won't scale. Verify with `kubectl top pods`.
- `nginx-unprivileged` listens on **8080** (not 80) by design — the container runs as
  non-root. The Service's `targetPort` must be 8080; that's already set in the chart.
- Resource **requests** must be set for CPU-based HPA math to work; they're defined in the chart's
  values.

## How it differs from real Azure

- On AKS the same chart works, but `Service type: LoadBalancer` provisions a real Azure Load
  Balancer + public IP, the HPA scales pods which may in turn trigger the **cluster autoscaler**
  to add nodes, and images usually come from Azure Container Registry. Locally it's all one
  Docker host with a local load balancer and the local `registry:2`.
