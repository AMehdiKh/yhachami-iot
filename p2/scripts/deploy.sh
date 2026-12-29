#!/bin/bash

set -euo pipefail

echo "Applying Kubernetes manifests..."
kubectl apply -k "${SHARED_DIR}"

for app in app1 app2 app3; do
  kubectl rollout status "deployment/$app" --timeout=600s
done
