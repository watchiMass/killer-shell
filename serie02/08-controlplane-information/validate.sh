#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

F=/opt/course/8/controlplane-components.txt
[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"

line() { grep -i "^$1:" "$F" | head -n1 || true; }

check() {
  local component="$1" expected="$2"
  local l
  l="$(line "$component" || true)"
  [ -n "$l" ] || fail "missing line for $component"
  printf '%s' "$l" | grep -qi "$expected" \
    || fail "$component must be '$expected' (got: $l)"
}

check kubelet process
check kube-apiserver static-pod
check kube-scheduler static-pod
check kube-controller-manager static-pod
check etcd static-pod

dns_line="$(line dns || true)"
[ -n "$dns_line" ] || fail "missing line for dns"
printf '%s' "$dns_line" | grep -qi 'pod' || fail "dns must be started as a pod (got: $dns_line)"
printf '%s' "$dns_line" | grep -qi 'coredns' || fail "dns application name coredns is missing (got: $dns_line)"

echo "Validation passed"
