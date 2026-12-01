#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n project-swan get pod api-contact >/dev/null 2>&1 \
  || fail "Pod api-contact not found in Namespace project-swan"

phase="$(kubectl -n project-swan get pod api-contact -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "Pod api-contact is not Running (phase=$phase)"

sa="$(kubectl -n project-swan get pod api-contact -o jsonpath='{.spec.serviceAccountName}')"
[ "$sa" = "secret-reader" ] || fail "Pod api-contact must use ServiceAccount secret-reader (got ${sa:-<empty>})"

image="$(kubectl -n project-swan get pod api-contact -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "nginx:1-alpine" ] || fail "Pod api-contact must use image nginx:1-alpine (got $image)"

F=/opt/course/9/result.json
[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"

grep -q '"items"' "$F" || fail "$F does not look like a Kubernetes SecretList (missing items)"
grep -q 'swan-secret-1' "$F" || fail "$F does not contain swan-secret-1"
grep -q 'swan-secret-2' "$F" || fail "$F does not contain swan-secret-2"

echo "Validation passed"
