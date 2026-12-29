#!/bin/bash

set -euo pipefail

if [[ $(dpkg --print-architecture) != amd64 ]]; then
  echo "Use an amd64 VM for wil42/playground." >&2
  exit 1
fi

apt-get update
apt-get install -y ca-certificates curl git

if ! command -v dockerd >/dev/null; then
  apt-get install -y docker.io
fi
if ! command -v docker >/dev/null; then
  apt-get install -y docker-cli
fi
systemctl enable --now docker
docker info >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

if ! command -v k3d >/dev/null; then
  curl -fsSL --retry 3 https://github.com/k3d-io/k3d/releases/download/v5.9.0/k3d-linux-amd64 -o k3d
  echo "06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0  k3d" | sha256sum -c -
  install -m 755 k3d /usr/local/bin/k3d
fi

if ! command -v kubectl >/dev/null; then
  curl -fsSL --retry 3 https://dl.k8s.io/release/v1.35.12/bin/linux/amd64/kubectl -o kubectl
  echo "8f92535a14b567adbda5b48f8192105ad42f53027d9b5f9edb869451809917e6  kubectl" | sha256sum -c -
  install -m 755 kubectl /usr/local/bin/kubectl
fi

k3d version
kubectl version --client
