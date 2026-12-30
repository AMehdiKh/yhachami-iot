#!/bin/bash

set -euo pipefail

apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y -qq

export INSTALL_K3S_EXEC="server --bind-address=$NODE_IP --node-ip=$NODE_IP --flannel-iface=enp0s8"
curl -fsSL --retry 3 https://get.k3s.io | sh -

echo "Waiting for K3s node to be ready..."
for _ in {1..60}; do
  kubectl wait --for=condition=Ready node --all --timeout=0 --request-timeout=3s 2>/dev/null && exit 0
  sleep 2
done

echo "K3s node did not become ready." >&2
exit 1
