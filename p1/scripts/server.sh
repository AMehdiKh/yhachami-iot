#!/bin/bash

set -euo pipefail

PRIVATE_IFACE="enp0s8"

export INSTALL_K3S_EXEC="--bind-address=${NODE_IP} --node-ip=${NODE_IP} --flannel-iface=${PRIVATE_IFACE}"
curl -sfL https://get.k3s.io | sh -

echo "Waiting for K3s node token..."
while [ ! -f /var/lib/rancher/k3s/server/node-token ]; do
  sleep 2
done

cp /var/lib/rancher/k3s/server/node-token "${SHARED_DIR}/node-token"
echo "Node token copied to ${SHARED_DIR}/node-token"
