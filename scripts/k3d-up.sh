#!/usr/bin/env bash
set -euo pipefail

# Create the k3d 'azlab' cluster (if absent), install ArgoCD, and optionally
# install the observability stack (prometheus/grafana) when requested.
#
# Usage:
#   ./scripts/k3d-up.sh                 # cluster + ArgoCD only
#   ./scripts/k3d-up.sh --observability # also install kube-prometheus-stack
#   WITH_OBS=1 ./scripts/k3d-up.sh      # same as --observability

WITH_OBS="${WITH_OBS:-0}"
for arg in "$@"; do
  case "$arg" in
    --observability)
      WITH_OBS=1
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      echo "Usage: $0 [--observability]" >&2
      exit 1
      ;;
  esac
done

# 1) Create the cluster if it does not already exist.
if k3d cluster list 2>/dev/null | awk 'NR>1 {print $1}' | grep -qx "azlab"; then
  echo "k3d cluster 'azlab' already exists; skipping creation."
else
  echo "Creating k3d cluster 'azlab'..."
  # Try with a registry binding first, fall back without it for resilience.
  k3d cluster create azlab --servers 1 --agents 1 -p "8080:80@loadbalancer" \
      --registry-use k3d-azlab-registry:0.0.0.0:5050 \
    || k3d cluster create azlab --servers 1 --agents 1 -p "8080:80@loadbalancer"
fi

# 2) Wait for nodes to be Ready.
echo "Waiting for nodes to become Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=120s

# 3) Install ArgoCD.
echo "Installing ArgoCD into namespace 'argocd'..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 4) Optional observability stack (OFF by default).
if [ "$WITH_OBS" -eq 1 ]; then
  echo "Installing observability stack (kube-prometheus-stack) into namespace 'monitoring'..."
  helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
  helm repo update
  kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
  helm upgrade --install kube-prom prometheus-community/kube-prometheus-stack -n monitoring
else
  echo "Skipping observability stack (use --observability or WITH_OBS=1 to enable)."
fi

cat <<'EOF'

k3d 'azlab' cluster is ready.

ArgoCD:
  - Port-forward the UI:
      kubectl port-forward -n argocd svc/argocd-server 8081:443
    then open https://localhost:8081
  - Get the initial admin password:
      kubectl -n argocd get secret argocd-initial-admin-secret \
        -o jsonpath="{.data.password}" | base64 -d; echo
    (username: admin)
EOF

if [ "$WITH_OBS" -eq 1 ]; then
  cat <<'EOF'

Observability (monitoring namespace):
  - Grafana:
      kubectl port-forward -n monitoring svc/kube-prom-grafana 3000:80
    then open http://localhost:3000 (default user: admin)
  - Prometheus:
      kubectl port-forward -n monitoring svc/kube-prom-kube-prometheus-prometheus 9090:9090
EOF
fi
