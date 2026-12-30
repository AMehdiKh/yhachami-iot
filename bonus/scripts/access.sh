#!/bin/bash
set -euo pipefail
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
trap 'jobs -pr | xargs -r kill' EXIT

kubectl -n gitlab port-forward svc/gitlab 8181:8181 &
kubectl -n argocd port-forward svc/argocd-server 8080:443 &

while true; do
  kubectl -n dev port-forward svc/gitlab-playground 8889:8888 &
  app=$!
  wait -n -p stopped || true
  [[ $stopped == "$app" ]] || exit 1
  sleep 2
done
