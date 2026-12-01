#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/12
kubectl create namespace project-tiger --dry-run=client -o yaml | kubectl apply -f - >/dev/null

# The exercise needs two schedulable nodes. Killercoda's two-node backend may
# keep the controlplane taint; remove it so both replicas can be scheduled.
kubectl taint nodes --all node-role.kubernetes.io/control-plane:NoSchedule- >/dev/null 2>&1 || true
kubectl taint nodes --all node-role.kubernetes.io/master:NoSchedule- >/dev/null 2>&1 || true
