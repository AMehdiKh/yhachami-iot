#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../confs"
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"
export GIT_TERMINAL_PROMPT=0
version=${1:-}
[[ $version =~ ^v[12]$ ]] || { echo 'Usage: push.sh v1|v2' >&2; exit 2; }

work=$(mktemp -d)
kubectl -n gitlab port-forward --address 127.0.0.1 svc/gitlab 18181:8181 >"$work/forward" &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -rf "$work"' EXIT
until grep -q '^Forwarding from' "$work/forward"; do
  kill -0 "$pid"
  sleep 0.2
done

git clone -q http://127.0.0.1:18181/root/ael-khel-iot.git "$work/repo"
if ! git -C "$work/repo" rev-parse --verify -q HEAD >/dev/null; then
  git -C "$work/repo" symbolic-ref HEAD refs/heads/main
  cp -r app "$work/repo/"
fi

cd "$work/repo"
sed -i "s|wil42/playground:v[12]$|wil42/playground:$version|" app/deployment.yaml
git add app
if ! git diff --cached --quiet; then
  git -c user.name='IoT Lab' -c user.email='iot@localhost.localdomain' commit -qm "Deploy playground $version"
  password=$(kubectl -n gitlab get secret gitlab-admin -o jsonpath='{.data.password}' | base64 -d)
  auth=$(printf 'root:%s' "$password" | base64 -w0)
  AUTH="Authorization: Basic $auth" git --config-env=http.extraHeader=AUTH \
    -c http.followRedirects=false push origin HEAD:main >&2
fi

git rev-parse HEAD
