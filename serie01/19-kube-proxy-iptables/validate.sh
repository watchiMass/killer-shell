#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
NS=project-hamster

kubectl -n "$NS" get pod p2-pod >/dev/null 2>&1 || fail "Pod p2-pod not found in $NS"
image="$(kubectl -n "$NS" get pod p2-pod -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "nginx:1-alpine" ] || fail "Pod p2-pod must use image nginx:1-alpine (got $image)"

if kubectl -n "$NS" get service p2-service >/dev/null 2>&1; then
  fail "Service p2-service still exists; delete it after saving the iptables rules"
fi

TXT=""
if [ -f /opt/course/p2/iptables.txt ]; then
  TXT="$(cat /opt/course/p2/iptables.txt)"
elif ssh -o StrictHostKeyChecking=no node01 'test -f /opt/course/p2/iptables.txt' >/dev/null 2>&1; then
  TXT="$(ssh -o StrictHostKeyChecking=no node01 'cat /opt/course/p2/iptables.txt')"
else
  fail "missing /opt/course/p2/iptables.txt (checked controlplane and node01)"
fi

[ -n "$TXT" ] || fail "iptables.txt is empty"
printf '%s\n' "$TXT" | grep -Eq 'KUBE-SVC|KUBE-SEP|KUBE-MARK|DNAT' \
  || fail "iptables.txt does not contain kube-proxy rules for the Service"

echo "Validation passed"
