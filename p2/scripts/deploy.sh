#!/bin/bash

set -euo pipefail

echo "Applying Kubernetes manifests..."
kubectl apply -k "${SHARED_DIR}"

for app in app1 app2 app3; do
  kubectl rollout status "deployment/$app" --timeout=600s
done

kubectl -n kube-system wait --for=create deployment/traefik --timeout=600s
kubectl -n kube-system rollout status deployment/traefik --timeout=600s
