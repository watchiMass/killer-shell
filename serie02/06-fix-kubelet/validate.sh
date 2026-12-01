#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

ready="$(kubectl get node node01 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
[ "$ready" = "True" ] || fail "node01 is not Ready (Ready=$ready)"

ssh -o StrictHostKeyChecking=no node01 'systemctl is-active --quiet kubelet' \
  || fail "kubelet is not active on node01"

kubectl -n default get pod success >/dev/null 2>&1 || fail "Pod success not found in Namespace default"

image="$(kubectl -n default get pod success -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "nginx:1-alpine" ] || fail "Pod success must use image nginx:1-alpine (got $image)"

phase="$(kubectl -n default get pod success -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "Pod success is not Running (phase=$phase)"

echo "Validation passed"
