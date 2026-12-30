#!/bin/bash
set -euo pipefail

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq

export INSTALL_K3S_EXEC="server --bind-address=$NODE_IP --node-ip=$NODE_IP --flannel-iface=enp0s8"
curl -fsSL --retry 3 https://get.k3s.io | sh -

kubectl wait --for=create "node/${HOSTNAME,,}" --timeout=120s
kubectl wait --for=condition=Ready node --all --timeout=180s
install -m 600 /var/lib/rancher/k3s/server/node-token "$SHARED_DIR/node-token"
