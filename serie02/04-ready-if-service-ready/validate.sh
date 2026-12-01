#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n default get pod ready-if-service-ready >/dev/null 2>&1 \
  || fail "Pod ready-if-service-ready not found"

image="$(kubectl -n default get pod ready-if-service-ready -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "nginx:1-alpine" ] || fail "Pod ready-if-service-ready must use nginx:1-alpine (got $image)"

live="$(kubectl -n default get pod ready-if-service-ready -o jsonpath='{.spec.containers[0].livenessProbe.exec.command}')"
printf '%s' "$live" | grep -qw 'true' || fail "LivenessProbe must execute true"

ready_exec="$(kubectl -n default get pod ready-if-service-ready -o jsonpath='{.spec.containers[0].readinessProbe.exec.command}')"
ready_host="$(kubectl -n default get pod ready-if-service-ready -o jsonpath='{.spec.containers[0].readinessProbe.httpGet.host}')"
ready_port="$(kubectl -n default get pod ready-if-service-ready -o jsonpath='{.spec.containers[0].readinessProbe.httpGet.port}')"

if printf '%s' "$ready_exec" | grep -q 'service-am-i-ready'; then
  :
elif [ "$ready_host" = "service-am-i-ready" ] && [ "$ready_port" = "80" ]; then
  :
else
  fail "ReadinessProbe must check http://service-am-i-ready:80"
fi

kubectl -n default get pod am-i-ready >/dev/null 2>&1 \
  || fail "Pod am-i-ready not found"

label="$(kubectl -n default get pod am-i-ready -o jsonpath='{.metadata.labels.id}')"
[ "$label" = "cross-server-ready" ] || fail "Pod am-i-ready must have label id=cross-server-ready"

kubectl -n default wait --for=condition=Ready pod/am-i-ready --timeout=90s >/dev/null 2>&1 \
  || fail "Pod am-i-ready is not Ready"

endpoints="$(kubectl -n default get endpoints service-am-i-ready -o jsonpath='{.subsets[0].addresses[0].ip}' 2>/dev/null || true)"
[ -n "$endpoints" ] || fail "Service service-am-i-ready has no endpoint; check the Pod label/selector"

kubectl -n default wait --for=condition=Ready pod/ready-if-service-ready --timeout=90s >/dev/null 2>&1 \
  || fail "Pod ready-if-service-ready is not Ready"

echo "Validation passed"
