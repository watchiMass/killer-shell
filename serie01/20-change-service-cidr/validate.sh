#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n default get pod check-ip >/dev/null 2>&1 || fail "Pod check-ip not found in default"
image="$(kubectl -n default get pod check-ip -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "Pod check-ip must use image httpd:2-alpine (got $image)"

for svc in check-ip-service check-ip-service2; do
  kubectl -n default get service "$svc" >/dev/null 2>&1 || fail "Service $svc not found in default"
done

# The apiserver must advertise the new range. Check the static Pod manifest and
# the running Pod, so the check works while the apiserver is restarting.
API_MANIFEST=/etc/kubernetes/manifests/kube-apiserver.yaml
api_ok=0
if [ -f "$API_MANIFEST" ] && grep -q -- '--service-cluster-ip-range=11.96.0.0/12' "$API_MANIFEST"; then
  api_ok=1
fi
if [ "$api_ok" -eq 0 ]; then
  running="$(kubectl -n kube-system get pod -l component=kube-apiserver -o jsonpath='{.items[0].spec.containers[0].command[*]}' 2>/dev/null || true)"
  printf '%s' "$running" | grep -q -- '--service-cluster-ip-range=11.96.0.0/12' && api_ok=1
fi
[ "$api_ok" -eq 1 ] || fail "kube-apiserver is not configured with --service-cluster-ip-range=11.96.0.0/12"

# If kube-controller-manager has the flag in its manifest, it must be updated too.
KCM_MANIFEST=/etc/kubernetes/manifests/kube-controller-manager.yaml
if [ -f "$KCM_MANIFEST" ] && grep -q -- '--service-cluster-ip-range=' "$KCM_MANIFEST"; then
  grep -q -- '--service-cluster-ip-range=11.96.0.0/12' "$KCM_MANIFEST" \
    || fail "kube-controller-manager still uses the old Service CIDR"
fi

ip="$(kubectl -n default get service check-ip-service2 -o jsonpath='{.spec.clusterIP}')"
[ -n "$ip" ] || fail "check-ip-service2 has no ClusterIP"

first="${ip%%.*}"
rest="${ip#*.}"
second="${rest%%.*}"
if [ "$first" != "11" ] || [ "$second" -lt 96 ] || [ "$second" -gt 111 ]; then
  fail "check-ip-service2 IP $ip is not in 11.96.0.0/12"
fi

endpoints="$(kubectl -n default get endpoints check-ip-service2 -o jsonpath='{.subsets[0].addresses[0].ip}' 2>/dev/null || true)"
[ -n "$endpoints" ] || fail "check-ip-service2 has no endpoints pointing to the Pod"

echo "Validation passed"
