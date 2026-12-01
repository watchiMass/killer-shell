#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
NS=project-tiger

kubectl -n "$NS" get pod tigers-reunite >/dev/null 2>&1 \
  || fail "Pod tigers-reunite not found in $NS"

image="$(kubectl -n "$NS" get pod tigers-reunite -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "Pod must use image httpd:2-alpine (got $image)"

pl="$(kubectl -n "$NS" get pod tigers-reunite -o jsonpath='{.metadata.labels.pod}')"
cl="$(kubectl -n "$NS" get pod tigers-reunite -o jsonpath='{.metadata.labels.container}')"
[ "$pl" = "container" ] || fail "Pod label pod=container is missing"
[ "$cl" = "pod" ] || fail "Pod label container=pod is missing"

phase="$(kubectl -n "$NS" get pod tigers-reunite -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "Pod tigers-reunite is not Running (phase=$phase)"

TXT=""
if [ -f /opt/course/17/pod-container.txt ]; then
  TXT="$(cat /opt/course/17/pod-container.txt)"
elif ssh -o StrictHostKeyChecking=no node01 'test -f /opt/course/17/pod-container.txt' >/dev/null 2>&1; then
  TXT="$(ssh -o StrictHostKeyChecking=no node01 'cat /opt/course/17/pod-container.txt')"
else
  fail "missing /opt/course/17/pod-container.txt (checked controlplane and node01)"
fi

[ -n "$TXT" ] || fail "pod-container.txt is empty"
printf '%s\n' "$TXT" | grep -Eq '[0-9a-f]{64}' \
  || fail "pod-container.txt does not contain a container ID"
printf '%s\n' "$TXT" | grep -Eqi 'containerd|runc|runtimeType' \
  || fail "pod-container.txt does not contain the container runtime type"

LOG=""
if [ -f /opt/course/17/pod-container.log ]; then
  LOG=1
elif ssh -o StrictHostKeyChecking=no node01 'test -s /opt/course/17/pod-container.log' >/dev/null 2>&1; then
  LOG=1
fi
[ -n "$LOG" ] || fail "missing or empty /opt/course/17/pod-container.log (checked controlplane and node01)"

echo "Validation passed"
