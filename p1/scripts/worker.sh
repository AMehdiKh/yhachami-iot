#!/bin/bash
set -euo pipefail

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq

token="$SHARED_DIR/node-token"
for _ in {1..60}; do
  [[ -s "$token" ]] && break
  sleep 3
done
[[ -s "$token" ]] || { echo "Missing K3s token. Start the server first." >&2; exit 1; }

export K3S_URL="https://$SERVER_IP:6443"
K3S_TOKEN=$(cat "$token")
export K3S_TOKEN
export INSTALL_K3S_EXEC="agent --node-ip=$NODE_IP --flannel-iface=enp0s8"
curl -fsSL --retry 3 https://get.k3s.io | sh -
