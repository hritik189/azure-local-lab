#!/usr/bin/env bash
set -euo pipefail

# Delete the k3d 'azlab' cluster.
echo "Deleting k3d cluster 'azlab'..."
k3d cluster delete azlab
echo "k3d cluster 'azlab' deleted."
