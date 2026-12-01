#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl get node node01 >/dev/null 2>&1 || fail "node01 is not part of the cluster"

ready="$(kubectl get node node01 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')"
[ "$ready" = "True" ] || fail "node01 is not Ready (Ready=$ready)"

ssh -o StrictHostKeyChecking=no node01 'systemctl is-active --quiet kubelet' \
  || fail "kubelet is not active on node01"

cp_version="$(kubectl get node controlplane -o jsonpath='{.status.nodeInfo.kubeletVersion}')"
node_version="$(kubectl get node node01 -o jsonpath='{.status.nodeInfo.kubeletVersion}')"
[ "$cp_version" = "$node_version" ] \
  || fail "version mismatch: controlplane=$cp_version node01=$node_version"

echo "Validation passed"
