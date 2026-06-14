#!/usr/bin/env bash
set -euo pipefail

# Tear down the core lab services. Keeps volumes unless --volumes is passed.
cd "$(dirname "$0")/.."

REMOVE_VOLUMES=0
for arg in "$@"; do
  case "$arg" in
    --volumes)
      REMOVE_VOLUMES=1
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      echo "Usage: $0 [--volumes]" >&2
      exit 1
      ;;
  esac
done

if [ "$REMOVE_VOLUMES" -eq 1 ]; then
  echo "Stopping lab core services and removing volumes..."
  docker-compose down --volumes
else
  echo "Stopping lab core services (volumes preserved)..."
  docker-compose down
fi

echo "Lab core is down."
