#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/8

# Simulate the "node is not part of the cluster" state: remove the Node object
# and reset the worker. The candidate has to generate a join command and run it.
kubectl delete node node01 --ignore-not-found >/dev/null 2>&1 || true
ssh -o StrictHostKeyChecking=no node01 \
  'kubeadm reset -f --cri-socket unix:///run/containerd/containerd.sock >/dev/null 2>&1 || true; systemctl stop kubelet >/dev/null 2>&1 || true' \
  >/dev/null 2>&1 || true

# Give the API a moment to reflect the removal.
for _ in $(seq 1 30); do
  kubectl get node node01 >/dev/null 2>&1 || break
  sleep 1
done
