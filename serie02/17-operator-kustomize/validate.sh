#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
NS=operator-prod

kubectl -n "$NS" get deployment operator >/dev/null 2>&1 \
  || fail "Deployment operator not found in $NS"
kubectl -n "$NS" rollout status deployment/operator --timeout=60s >/dev/null 2>&1 \
  || fail "Deployment operator is not available"

kubectl -n "$NS" get role operator-role >/dev/null 2>&1 \
  || fail "Role operator-role not found in $NS"

role_json="$(kubectl -n "$NS" get role operator-role -o json)"
command -v python3 >/dev/null 2>&1 || fail "python3 is required to validate the Role"

python3 - "$role_json" <<'PY' || exit 1
import json
import sys

role = json.loads(sys.argv[1])
rules = role.get("rules") or []

def allows(resource):
    for rule in rules:
        groups = rule.get("apiGroups") or []
        resources = rule.get("resources") or []
        verbs = rule.get("verbs") or []
        if ("example.com" in groups or "*" in groups) \
           and (resource in resources or "*" in resources) \
           and ("get" in verbs or "*" in verbs) \
           and ("list" in verbs or "*" in verbs):
            return True
    return False

missing = [r for r in ("students", "professors") if not allows(r)]
if missing:
    print("FAIL: Role operator-role cannot get/list: " + ", ".join(missing), file=sys.stderr)
    sys.exit(1)
print("Role permissions are correct")
PY

kubectl -n "$NS" get students.example.com student4 >/dev/null 2>&1 \
  || fail "Student student4 not found in $NS"

name="$(kubectl -n "$NS" get students.example.com student4 -o jsonpath='{.spec.name}')"
description="$(kubectl -n "$NS" get students.example.com student4 -o jsonpath='{.spec.description}')"
[ -n "$name" ] || fail "Student student4 must have spec.name"
[ -n "$description" ] || fail "Student student4 must have spec.description"

echo "Validation passed"
