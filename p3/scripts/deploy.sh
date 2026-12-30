#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../confs"

sudo_cmd=""
docker info >/dev/null 2>&1 || sudo_cmd=sudo
$sudo_cmd k3d cluster list iot >/dev/null 2>&1 ||
  $sudo_cmd k3d cluster create iot \
    --api-port 127.0.0.1:6550 \
    --port 127.0.0.1:8888:30888@loadbalancer \
    --k3s-arg '--disable=traefik@server:0' \
    --kubeconfig-update-default=false --kubeconfig-switch-context=false

umask 077
mkdir -p "$HOME/.kube"
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
$sudo_cmd k3d kubeconfig get iot > "$KUBECONFIG"

kubectl apply -f namespaces.yaml
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.7/manifests/install.yaml
kubectl rollout status -n argocd deployment,statefulset --timeout=15m

# A previous commit can still show as Synced.
repo=$(kubectl apply -f application.yaml -o jsonpath='{.spec.source.repoURL}')
revision=$(GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code "$repo" refs/heads/main | cut -f1)
kubectl wait -f application.yaml --for=jsonpath='{.status.sync.revision}'="$revision" --timeout=5m
kubectl wait -f application.yaml --for=jsonpath='{.status.sync.status}'=Synced --timeout=5m
kubectl rollout status -n dev deployment/wil-playground --timeout=15m

curl -fsS --retry 10 --retry-all-errors --retry-delay 2 -m 5 -w '\n' http://localhost:8888/
