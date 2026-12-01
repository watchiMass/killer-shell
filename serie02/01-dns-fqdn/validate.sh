#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=lima-control

expect() {
  local key="$1" want="$2"
  local got
  got="$(kubectl -n "$NS" get configmap dns-config -o jsonpath="{.data.$key}" 2>/dev/null || true)"
  [ "$got" = "$want" ] || fail "$key must be '$want' (got '${got}')"
}

expect DNS_1 "kubernetes.default.svc.cluster.local"
expect DNS_2 "department.lima-workload.svc.cluster.local"
expect DNS_3 "section100.department.lima-workload.svc.cluster.local"
expect DNS_4 "1-2-3-4.kube-system.pod.cluster.local"

kubectl -n "$NS" rollout status deployment/controller --timeout=120s >/dev/null 2>&1 \
  || fail "Deployment controller is not available"

# The running Pod must have picked up the new values.
for pair in "DNS_1:kubernetes.default.svc.cluster.local" \
            "DNS_2:department.lima-workload.svc.cluster.local" \
            "DNS_3:section100.department.lima-workload.svc.cluster.local" \
            "DNS_4:1-2-3-4.kube-system.pod.cluster.local"; do
  key="${pair%%:*}"
  want="${pair#*:}"
  got="$(kubectl -n "$NS" exec deploy/controller -- printenv "$key" 2>/dev/null || true)"
  [ "$got" = "$want" ] || fail "running controller Pod has $key='$got', expected '$want' (restart the Deployment?)"
done

# Functional DNS checks from inside the controller Pod.
for name in kubernetes.default.svc.cluster.local \
            department.lima-workload.svc.cluster.local \
            section100.department.lima-workload.svc.cluster.local \
            1-2-3-4.kube-system.pod.cluster.local; do
  out="$(kubectl -n "$NS" exec deploy/controller -- nslookup "$name" 2>&1 || true)"
  printf '%s\n' "$out" | grep -q 'Name:' \
    || fail "DNS resolution failed for $name: $out"
  printf '%s\n' "$out" | grep -q 'Address:' \
    || fail "DNS resolution failed for $name: $out"
done

echo "Validation passed"
