#!/usr/bin/env bash
set -euo pipefail

# Bring up the core lab services (floci-az emulator + local registry).
cd "$(dirname "$0")/.."

echo "Starting lab core services (floci-az + registry)..."
docker-compose up -d

# Poll the storage endpoint until it responds (~30s timeout, non-fatal).
echo -n "Waiting for Azure Storage endpoint on http://localhost:4577 "
ready=0
for _ in $(seq 1 30); do
  if curl -fsS -o /dev/null "http://localhost:4577" 2>/dev/null; then
    ready=1
    break
  fi
  echo -n "."
  sleep 1
done
echo

if [ "$ready" -eq 1 ]; then
  echo "Storage endpoint is responding at http://localhost:4577"
else
  echo "WARN: Storage endpoint did not respond within ~30s (it may still be starting)."
fi

cat <<'EOF'

Lab core is up.
  - Storage (blob/queue/table): http://localhost:4577
  - AMQP (Service Bus / Event Hubs): localhost:5672, localhost:5673
  - Local registry: localhost:5000
  - Inspect the emulator UI with: floci-ui

NOTE: the k3d cluster is separate. Start it with:
  ./scripts/k3d-up.sh
EOF
