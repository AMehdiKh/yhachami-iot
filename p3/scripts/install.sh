#!/bin/bash
set -euo pipefail

[[ $(dpkg --print-architecture) == amd64 ]] || { echo "Use an amd64 VM." >&2; exit 1; }

apt-get update
apt-get install -y ca-certificates curl git
command -v dockerd >/dev/null || apt-get install -y docker.io
command -v docker >/dev/null || apt-get install -y docker-cli
systemctl enable --now docker
docker info >/dev/null

download=$(mktemp)
trap 'rm "$download"' EXIT
install_tool() {
  local name=$1 url=$2 checksum=$3
  command -v "$name" >/dev/null && return 0
  echo "Installing $name..."
  curl -fsSL --retry 3 "$url" -o "$download"
  echo "$checksum  $download" | sha256sum -c -
  install -m 755 "$download" "/usr/local/bin/$name"
}

install_tool k3d https://github.com/k3d-io/k3d/releases/download/v5.9.0/k3d-linux-amd64 \
  06d8f25bc3a971c4eb29e0ff08429b180402db0f4dec838c9eac427e296800a0
install_tool kubectl https://dl.k8s.io/release/v1.35.12/bin/linux/amd64/kubectl \
  8f92535a14b567adbda5b48f8192105ad42f53027d9b5f9edb869451809917e6

k3d version
kubectl version --client
