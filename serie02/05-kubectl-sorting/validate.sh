#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

A=/opt/course/5/find_pods.sh
B=/opt/course/5/find_pods_uid.sh

[ -f "$A" ] || fail "missing $A"
[ -f "$B" ] || fail "missing $B"

grep -Eq 'kubectl[[:space:]]+get[[:space:]]+pods' "$A" \
  || fail "$A must use kubectl get pods"
grep -Eq -- '--sort-by[= ]+'"'"'?\.metadata\.creationTimestamp' "$A" \
  || fail "$A must sort by .metadata.creationTimestamp"
grep -Eq -- '(-A|--all-namespaces)' "$A" \
  || fail "$A must list Pods in all Namespaces"

grep -Eq 'kubectl[[:space:]]+get[[:space:]]+pods' "$B" \
  || fail "$B must use kubectl get pods"
grep -Eq -- '--sort-by[= ]+'"'"'?\.metadata\.uid' "$B" \
  || fail "$B must sort by .metadata.uid"
grep -Eq -- '(-A|--all-namespaces)' "$B" \
  || fail "$B must list Pods in all Namespaces"

echo "Validation passed"
