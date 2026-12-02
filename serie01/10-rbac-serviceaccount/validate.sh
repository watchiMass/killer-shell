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

# Validate each rule independently while allowing either one combined rule or
# separate rules for the two resources.
role_rules="$(kubectl -n "$NS" get role "$SA" -o jsonpath='{range .rules[*]}{range .apiGroups[*]}G{.},{end}|{range .resources[*]}R{.},{end}|{range .verbs[*]}V{.},{end}{"\n"}{end}')"
[ -n "$role_rules" ] || fail "Role must contain rules for secrets and configmaps"

has_secrets=false
has_configmaps=false
while IFS= read -r rule || [ -n "$rule" ]; do
  IFS='|' read -r groups resources verbs <<< "$rule"

  [ -n "$groups" ] \
    || fail "Every Role rule must use the core API group (apiGroups: [\"\"])"
  IFS=, read -ra rule_groups <<< "${groups%,}"
  for group in "${rule_groups[@]}"; do
    [ "$group" = "G" ] \
      || fail "Every Role rule must use only the core API group (apiGroups: [\"\"])"
  done

  [ -n "$verbs" ] \
    || fail "Every Role rule must grant only the create verb"
  IFS=, read -ra rule_verbs <<< "${verbs%,}"
  for verb in "${rule_verbs[@]}"; do
    [ "$verb" = "Vcreate" ] \
      || fail "Every Role rule must grant only the create verb"
  done
  [ -n "$resources" ] \
    || fail "Every Role rule must specify secrets and/or configmaps"

  IFS=, read -ra rule_resources <<< "${resources%,}"
  for resource in "${rule_resources[@]}"; do
    case "$resource" in
      Rsecrets) has_secrets=true ;;
      Rconfigmaps) has_configmaps=true ;;
      *) fail "Role must grant only secrets and configmaps; got: ${resource#R}" ;;
    esac
  done
done <<< "$role_rules"

[ "$has_secrets" = true ] && [ "$has_configmaps" = true ] \
  || fail "Role must grant create access to both secrets and configmaps"

role_namespace="$(kubectl -n "$NS" get role "$SA" -o jsonpath='{.metadata.namespace}')"
[ "$role_namespace" = "$NS" ] \
  || fail "Role $SA must be in Namespace $NS (got ${role_namespace:-<empty>})"

binding_namespace="$(kubectl -n "$NS" get rolebinding "$SA" -o jsonpath='{.metadata.namespace}')"
[ "$binding_namespace" = "$NS" ] \
  || fail "RoleBinding $SA must be in Namespace $NS (got ${binding_namespace:-<empty>})"

subjects="$(kubectl -n "$NS" get rolebinding "$SA" -o jsonpath='{range .subjects[*]}{.kind}/{.name}/{.namespace}{"\n"}{end}')"
mapfile -t subject_list <<< "$subjects"
[ "${#subject_list[@]}" -eq 1 ] && [ "${subject_list[0]}" = "ServiceAccount/$SA/$NS" ] \
  || fail "RoleBinding must bind only ServiceAccount $SA in $NS"

role_ref="$(kubectl -n "$NS" get rolebinding "$SA" -o jsonpath='{.roleRef.apiGroup}/{.roleRef.kind}/{.roleRef.name}')"
[ "$role_ref" = "rbac.authorization.k8s.io/Role/$SA" ] \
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
