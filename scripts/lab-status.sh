#!/usr/bin/env bash
set -euo pipefail

# Show status of the core lab services and the k3d cluster.
cd "$(dirname "$0")/.."

echo "=== docker-compose services ==="
docker-compose ps

echo
echo "=== Azure Storage endpoint (http://localhost:4577) ==="
if curl -fsS -o /dev/null "http://localhost:4577" 2>/dev/null; then
  echo "OK: storage endpoint is responding."
else
  echo "DOWN: storage endpoint is not responding."
fi

echo
echo "=== k3d cluster 'azlab' ==="
if command -v k3d >/dev/null 2>&1; then
  if k3d cluster list 2>/dev/null | awk 'NR>1 {print $1}' | grep -qx "azlab"; then
    echo "PRESENT: k3d cluster 'azlab' exists."
    k3d cluster list azlab
  else
    echo "ABSENT: no k3d cluster named 'azlab'. Start it with ./scripts/k3d-up.sh"
  fi
else
  echo "k3d is not available on PATH (rebuild the environment first)."
fi
