#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

B=/opt/course/16/coredns_backup.yaml

[ -f "$B" ] || fail "missing $B"
[ -s "$B" ] || fail "$B is empty"
grep -q 'kind: ConfigMap' "$B" || fail "$B must be a ConfigMap YAML backup"
grep -q 'Corefile' "$B" || fail "$B does not contain the Corefile key"
grep -q 'kubernetes cluster.local' "$B" || fail "$B does not contain the original cluster.local configuration"

kubectl -n kube-system get configmap coredns >/dev/null 2>&1 \
  || fail "CoreDNS ConfigMap coredns not found in kube-system"

corefile="$(kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}')"
printf '%s\n' "$corefile" | grep -q 'custom-domain' \
  || fail "CoreDNS Corefile does not contain a custom-domain server block"
printf '%s\n' "$corefile" | grep -q 'kubernetes custom-domain' \
  || fail "CoreDNS Corefile does not use the kubernetes plugin for custom-domain"

# Functional DNS test.
kubectl -n default delete pod dns-check --ignore-not-found >/dev/null 2>&1 || true
kubectl -n default run dns-check --image=busybox:1 --restart=Never --command -- \
  sh -c 'nslookup kubernetes.default.svc.cluster.local; nslookup kubernetes.default.svc.custom-domain' \
  >/dev/null 2>&1 || fail "could not start the busybox DNS test Pod"

for _ in $(seq 1 60); do
  phase="$(kubectl -n default get pod dns-check -o jsonpath='{.status.phase}' 2>/dev/null || true)"
  [ "$phase" = "Succeeded" ] || [ "$phase" = "Failed" ] && break
  sleep 1
done

out="$(kubectl -n default logs dns-check 2>/dev/null || true)"
kubectl -n default delete pod dns-check --ignore-not-found >/dev/null 2>&1 || true

printf '%s\n' "$out" | grep -q 'Address' \
  || fail "DNS test produced no address: $out"
custom_ips="$(printf '%s\n' "$out" | awk '/custom-domain/{found=1} found && /Address/{print}' | grep -c 'Address' || true)"
[ "$custom_ips" -ge 1 ] || fail "custom-domain did not resolve: $out"

echo "Validation passed"
