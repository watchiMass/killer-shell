#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=project-hamster
SA=processor

kubectl -n "$NS" get serviceaccount "$SA" >/dev/null 2>&1 \
  || fail "ServiceAccount $SA not found in $NS"

kubectl -n "$NS" get role "$SA" >/dev/null 2>&1 \
  || fail "Role $SA not found in $NS"

kubectl -n "$NS" get rolebinding "$SA" >/dev/null 2>&1 \
  || fail "RoleBinding $SA not found in $NS"

# The Role must contain only the create verb and only secrets/configmaps.
resources="$(kubectl -n "$NS" get role "$SA" -o jsonpath='{range .rules[*]}{.resources[*]}{"\n"}{end}' | sed '/^$/d' | sort -u)"
verbs="$(kubectl -n "$NS" get role "$SA" -o jsonpath='{range .rules[*]}{.verbs[*]}{"\n"}{end}' | sed '/^$/d' | sort -u)"
groups="$(kubectl -n "$NS" get role "$SA" -o jsonpath='{range .rules[*]}{.apiGroups[*]}{"\n"}{end}' | sed '/^$/d' | sort -u)"

[ "$resources" = $'configmaps\nsecrets' ] \
  || fail "Role must grant only secrets and configmaps; got: $(echo "$resources" | paste -sd, -)"

[ "$verbs" = "create" ] \
  || fail "Role must grant only the create verb; got: $(echo "$verbs" | paste -sd, -)"

[ -z "$groups" ] \
  || fail "Role must use the core API group (apiGroups: [\"\"]); got: $groups"

subject="$(kubectl -n "$NS" get rolebinding "$SA" -o jsonpath='{.subjects[0].kind}/{.subjects[0].name}')"
[ "$subject" = "ServiceAccount/$SA" ] \
  || fail "RoleBinding must bind ServiceAccount $SA (got ${subject:-<empty>})"

role_ref="$(kubectl -n "$NS" get rolebinding "$SA" -o jsonpath='{.roleRef.kind}/{.roleRef.name}')"
[ "$role_ref" = "Role/$SA" ] \
  || fail "RoleBinding must reference Role $SA (got ${role_ref:-<empty>})"

kubectl auth can-i create secrets   --as="system:serviceaccount:$NS:$SA" -n "$NS" | grep -qx yes \
  || fail "ServiceAccount cannot create secrets"
kubectl auth can-i create configmaps --as="system:serviceaccount:$NS:$SA" -n "$NS" | grep -qx yes \
  || fail "ServiceAccount cannot create configmaps"
kubectl auth can-i get secrets      --as="system:serviceaccount:$NS:$SA" -n "$NS" | grep -qx no \
  || fail "ServiceAccount must not be able to get secrets"
kubectl auth can-i create pods      --as="system:serviceaccount:$NS:$SA" -n "$NS" | grep -qx no \
  || fail "ServiceAccount must not be able to create pods"
kubectl auth can-i create secrets   --as="system:serviceaccount:$NS:$SA" -n default | grep -qx no \
  || fail "ServiceAccount must not be able to create secrets in another Namespace"

echo "Validation passed"
