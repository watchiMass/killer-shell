#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n project-h800 get statefulset o3db >/dev/null 2>&1 \
  || fail "StatefulSet o3db not found in Namespace project-h800"

replicas="$(kubectl -n project-h800 get statefulset o3db -o jsonpath='{.spec.replicas}')"
[ "$replicas" = "1" ] || fail "StatefulSet o3db must have 1 replica (got $replicas)"

count="$(kubectl -n project-h800 get pods -l app=o3db --no-headers 2>/dev/null | wc -l)"
[ "$count" -eq 1 ] || fail "expected exactly 1 o3db Pod, found $count"

kubectl -n project-h800 wait --for=condition=Ready pod -l app=o3db --timeout=60s >/dev/null 2>&1 \
  || fail "the remaining o3db Pod is not Ready"

echo "Validation passed"
