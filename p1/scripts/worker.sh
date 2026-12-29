#!/bin/bash
set -euo pipefail

PRIVATE_IFACE="enp0s8"

echo "Waiting for K3s server token..."
while [ ! -f "${SHARED_DIR}/node-token" ]; do
  sleep 5
done

export K3S_URL="https://${SERVER_IP}:6443"
export K3S_TOKEN=$(cat "${SHARED_DIR}/node-token")

export INSTALL_K3S_EXEC="--node-ip=${NODE_IP} --flannel-iface=${PRIVATE_IFACE}"
curl -sfL https://get.k3s.io | sh -

echo "K3s agent installed and joined the cluster"
