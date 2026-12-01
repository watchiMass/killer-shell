#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
NS=secret

kubectl get namespace "$NS" >/dev/null 2>&1 || fail "Namespace $NS not found"

kubectl -n "$NS" get secret secret1 >/dev/null 2>&1 || fail "Secret secret1 not found in $NS"
token="$(kubectl -n "$NS" get secret secret1 -o jsonpath='{.data.token}' | base64 -d)"
[ "$token" = "lab-token" ] || fail "Secret secret1 must contain token=lab-token"

kubectl -n "$NS" get secret secret2 >/dev/null 2>&1 || fail "Secret secret2 not found in $NS"
user="$(kubectl -n "$NS" get secret secret2 -o jsonpath='{.data.user}' | base64 -d)"
pass="$(kubectl -n "$NS" get secret secret2 -o jsonpath='{.data.pass}' | base64 -d)"
[ "$user" = "user1" ] || fail "Secret secret2 must contain user=user1"
[ "$pass" = "1234" ] || fail "Secret secret2 must contain pass=1234"

kubectl -n "$NS" get pod secret-pod >/dev/null 2>&1 || fail "Pod secret-pod not found in $NS"

image="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "busybox:1" ] || fail "Pod secret-pod must use image busybox:1 (got $image)"

command="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].command}')"
printf '%s' "$command" | grep -q 'sleep' || fail "Pod secret-pod must be kept running with sleep"

kubectl -n "$NS" wait --for=condition=Ready pod/secret-pod --timeout=90s >/dev/null 2>&1 \
  || fail "Pod secret-pod is not Ready"

secret_volume="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{range .spec.volumes[*]}{.name}{" "}{.secret.secretName}{"\n"}{end}' | awk '$2=="secret1"{print $1; exit}')"
[ -n "$secret_volume" ] || fail "Pod secret-pod must mount the Secret secret1 as a volume"

mount_path="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].volumeMounts[?(@.name=="'"$secret_volume"'")].mountPath}')"
[ "$mount_path" = "/tmp/secret1" ] || fail "Secret must be mounted at /tmp/secret1 (got ${mount_path:-<empty>})"

read_only="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].volumeMounts[?(@.name=="'"$secret_volume"'")].readOnly}')"
[ "$read_only" = "true" ] || fail "Secret volume must be mounted read-only"

env_user="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].env[?(@.name=="APP_USER")].valueFrom.secretKeyRef.name}')"
env_user_key="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].env[?(@.name=="APP_USER")].valueFrom.secretKeyRef.key}')"
env_pass="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].env[?(@.name=="APP_PASS")].valueFrom.secretKeyRef.name}')"
env_pass_key="$(kubectl -n "$NS" get pod secret-pod -o jsonpath='{.spec.containers[0].env[?(@.name=="APP_PASS")].valueFrom.secretKeyRef.key}')"

[ "$env_user" = "secret2" ] && [ "$env_user_key" = "user" ] \
  || fail "APP_USER must come from Secret secret2 key user"
[ "$env_pass" = "secret2" ] && [ "$env_pass_key" = "pass" ] \
  || fail "APP_PASS must come from Secret secret2 key pass"

got_user="$(kubectl -n "$NS" exec secret-pod -- printenv APP_USER 2>/dev/null || true)"
got_pass="$(kubectl -n "$NS" exec secret-pod -- printenv APP_PASS 2>/dev/null || true)"
[ "$got_user" = "user1" ] || fail "APP_USER inside the Pod is '${got_user}', expected user1"
[ "$got_pass" = "1234" ] || fail "APP_PASS inside the Pod is '${got_pass}', expected 1234"

got_token="$(kubectl -n "$NS" exec secret-pod -- cat /tmp/secret1/token 2>/dev/null || true)"
[ "$got_token" = "lab-token" ] || fail "mounted Secret file /tmp/secret1/token does not contain lab-token"

echo "Validation passed"
