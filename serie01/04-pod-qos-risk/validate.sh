#!/usr/bin/env bash
set -euo pipefail

F=/opt/course/4/pods-terminated-first.txt
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"

for pod in best-effort-a best-effort-b; do
  grep -qw "$pod" "$F" || fail "BestEffort Pod $pod should be in $F"
done

for pod in burstable-a guaranteed-a; do
  if grep -qw "$pod" "$F"; then
    fail "$pod is not a BestEffort Pod and should not be in $F"
  fi
done

echo "Validation passed"
