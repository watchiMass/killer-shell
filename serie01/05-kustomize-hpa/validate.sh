#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

for ns in api-gateway-staging api-gateway-prod; do
  kubectl get namespace "$ns" >/dev/null 2>&1 || fail "Namespace $ns is missing"
  kubectl -n "$ns" get deployment api-gateway >/dev/null 2>&1 \
    || fail "Deployment api-gateway missing in $ns"

  if kubectl -n "$ns" get configmap horizontal-scaling-config >/dev/null 2>&1; then
    fail "ConfigMap horizontal-scaling-config still exists in $ns"
  fi

  kubectl -n "$ns" get hpa api-gateway >/dev/null 2>&1 \
    || fail "HPA api-gateway missing in $ns"

  min="$(kubectl -n "$ns" get hpa api-gateway -o jsonpath='{.spec.minReplicas}')"
  [ "$min" = "2" ] || fail "HPA in $ns must have minReplicas=2 (got ${min:-<empty>})"

  target="$(kubectl -n "$ns" get hpa api-gateway -o jsonpath='{.spec.scaleTargetRef.name}')"
  [ "$target" = "api-gateway" ] || fail "HPA in $ns must target Deployment api-gateway"

  util="$(kubectl -n "$ns" get hpa api-gateway -o jsonpath='{.spec.metrics[0].resource.target.averageUtilization}')"
  [ "$util" = "50" ] || fail "HPA in $ns must target 50% average CPU utilization (got ${util:-<empty>})"

  metric="$(kubectl -n "$ns" get hpa api-gateway -o jsonpath='{.spec.metrics[0].resource.name}')"
  [ "$metric" = "cpu" ] || fail "HPA in $ns must use the cpu resource metric"
done

max_staging="$(kubectl -n api-gateway-staging get hpa api-gateway -o jsonpath='{.spec.maxReplicas}')"
[ "$max_staging" = "4" ] || fail "HPA in staging must have maxReplicas=4 (got ${max_staging:-<empty>})"

max_prod="$(kubectl -n api-gateway-prod get hpa api-gateway -o jsonpath='{.spec.maxReplicas}')"
[ "$max_prod" = "6" ] || fail "HPA in prod must have maxReplicas=6 (got ${max_prod:-<empty>})"

echo "Validation passed"
