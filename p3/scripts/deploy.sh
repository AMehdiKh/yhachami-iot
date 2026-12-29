#!/bin/bash

set -euo pipefail
cd "$(dirname "$0")/../confs"

# Only K3d needs access to Docker.
K3D=(k3d)
if ! docker info >/dev/null 2>&1; then
  K3D=(sudo k3d)
fi

if ! "${K3D[@]}" cluster list iot >/dev/null 2>&1; then
  "${K3D[@]}" cluster create iot \
    --api-port 127.0.0.1:6550 \
    --port 127.0.0.1:8888:30888@loadbalancer \
    --k3s-arg '--disable=traefik@server:0' \
    --kubeconfig-update-default=false --kubeconfig-switch-context=false
fi

# Keep kubectl separate from any existing K3s cluster.
umask 077
mkdir -p "$HOME/.kube"
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
"${K3D[@]}" kubeconfig get iot > "$KUBECONFIG"

echo "Installing Argo CD..."
kubectl apply -f namespaces.yaml
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.7/manifests/install.yaml
kubectl wait -n argocd --for=condition=Available deployment --all --timeout=15m
kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=15m

echo "Waiting for Argo CD to deploy wil-playground..."
repo=$(kubectl apply -f application.yaml -o jsonpath='{.spec.source.repoURL}')
revision=$(GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code "$repo" refs/heads/main | cut -f1)
kubectl wait -n argocd application/wil-playground --for=jsonpath='{.status.sync.revision}'="$revision" --timeout=5m
kubectl wait -n argocd application/wil-playground --for=jsonpath='{.status.sync.status}'=Synced --timeout=5m
kubectl rollout status -n dev deployment/wil-playground --timeout=15m

# The NodePort can take a moment to route traffic after the Pod becomes ready.
curl -fsS --retry 10 --retry-all-errors --retry-delay 2 --max-time 5 http://localhost:8888/
echo
