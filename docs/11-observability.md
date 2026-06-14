# 11 - Observability (Prometheus + Grafana)

## What it is

Metrics and dashboards for the cluster via the **kube-prometheus-stack** (Prometheus +
Grafana + exporters). It lets you watch the `azlab-app` deployment and its **HPA** behavior
([08-helm.md](./08-helm.md)) with real time-series data and dashboards.

This stack is **OFF by default** to keep the lab light — enable it explicitly.

## How to start it

```bash
# enable observability when bringing up the cluster
./scripts/k3d-up.sh --observability     # installs kube-prometheus-stack in namespace monitoring

kubectl get pods -n monitoring          # wait until Prometheus/Grafana are Running
```

If you already created the cluster without `--observability`, re-run the script with the flag
(or tear down with `./scripts/k3d-down.sh` first).

## CLI: create / read / delete

```bash
# read what's deployed
kubectl get pods,svc -n monitoring
helm list -n monitoring

# port-forward Grafana
kubectl port-forward svc/<grafana-svc> -n monitoring 3000:80

# Grafana admin password (kube-prometheus-stack default secret)
kubectl get secret -n monitoring <grafana-release>-grafana \
  -o jsonpath="{.data.admin-password}" | base64 -d; echo

# port-forward Prometheus to query raw metrics
kubectl port-forward svc/<prometheus-svc> -n monitoring 9090:9090

# remove it (re-run k3d-up.sh without the flag, or uninstall the release)
helm uninstall <release> -n monitoring
```

(Service names vary by chart release; `kubectl get svc -n monitoring` lists them.)

## SDK snippet (a query to try)

In Prometheus (`http://localhost:9090`) or Grafana's Explore, query CPU for the app:

```promql
sum(rate(container_cpu_usage_seconds_total{namespace="default", pod=~"azlab.*"}[2m])) by (pod)
```

Then generate load against `http://localhost:8080` and watch this rise while the HPA scales
`azlab-app` from 1 toward 5 replicas.

## How to inspect

- **Grafana** (`http://localhost:3000`, login `admin` + the password above) — the
  kube-prometheus-stack ships dashboards for cluster/pod CPU & memory.
- **Prometheus** (`http://localhost:9090`) — ad-hoc PromQL and target health.
- **`k9s`** alongside, to correlate replica count changes with the metrics.

## Gotchas

- It's **off by default** — without `--observability` there is no `monitoring` namespace.
- The stack is relatively heavy (several pods); on a constrained machine give it a minute to
  settle and check `kubectl get pods -n monitoring` for `Running`.
- HPA scaling uses **metrics-server** (see [08-helm.md](./08-helm.md)); Prometheus is for
  observability/dashboards, a separate component from the HPA's data source.

## How it differs from real Azure

- On AKS you'd typically use **Azure Monitor / Managed Prometheus + Managed Grafana** (or
  Container Insights) rather than self-hosting the stack. The PromQL and dashboard concepts are
  the same; the difference is who runs and scales the monitoring backend.
