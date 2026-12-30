#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../confs"
export KUBECONFIG="$HOME/.kube/k3d-iot.yaml"

kubectl get ns argocd dev
kubectl get ns gitlab >/dev/null 2>&1 || kubectl create ns gitlab
if ! kubectl -n gitlab get secret gitlab-admin >/dev/null 2>&1; then
  openssl rand -hex 24 | tr -d '\n' |
    kubectl -n gitlab create secret generic gitlab-admin --from-file=password=/dev/stdin
fi

kubectl apply -f gitlab.yaml
kubectl -n gitlab rollout status deploy/gitlab --timeout=30m

api=http://127.0.0.1:8181/api/v4/projects/root%2Fael-khel-iot
status=$(kubectl -n gitlab exec deploy/gitlab -- curl -sS -o /dev/null -w '%{http_code}' "$api")
case "$status" in
  200) exit 0 ;;
  404) echo 'Creating the GitLab project' ;;
  *) echo "GitLab returned HTTP $status" >&2; exit 1 ;;
esac

kubectl -n gitlab exec -i deploy/gitlab -- gitlab-rails runner - <<'RUBY'
ApplicationSetting.current.update!(signup_enabled: false)
owner = User.find_by_username('root')
project = Projects::CreateService.new(owner, {
  name: 'ael-khel-iot', path: 'ael-khel-iot', namespace_id: owner.namespace.id,
  visibility_level: Gitlab::VisibilityLevel::PUBLIC
}).execute
abort project.errors.full_messages.join(', ') unless project.persisted? && project.public?
RUBY
