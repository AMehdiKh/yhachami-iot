#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
version=${1:-}
[[ $version =~ ^v[12]$ ]] || { echo 'Usage: deploy.sh v1|v2' >&2; exit 2; }

./gitlab.sh
sha=$(./push.sh "$version")
kubectl apply -f ../confs/application.yaml

app=gitlab-playground
wait_for() {
  kubectl -n argocd wait "application/$app" --timeout=5m --for="jsonpath={.status.$1}=$2"
}
echo "Waiting for Argo CD to deploy $sha"
wait_for sync.revision "$sha"
wait_for sync.status Synced
kubectl -n dev rollout status "deploy/$app" --timeout=5m
wait_for health.status Healthy
kubectl -n argocd get applications -o wide

if [[ -n $(ss -Hlt 'sport = :8889') ]]; then
  body=$(curl -fs --retry 5 --retry-all-errors --retry-delay 1 -m 5 http://127.0.0.1:8889/)
else
  body=$(kubectl get --raw "/api/v1/namespaces/dev/services/http:$app:8888/proxy/")
fi
echo "$body"
grep -Eq "\"message\"[[:space:]]*:[[:space:]]*\"$version\"" <<<"$body"
