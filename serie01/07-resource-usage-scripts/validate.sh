#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f /opt/course/7/node.sh ] || fail "missing /opt/course/7/node.sh"
[ -f /opt/course/7/pod.sh ] || fail "missing /opt/course/7/pod.sh"

grep -Eq 'kubectl[[:space:]]+top[[:space:]]+nodes?' /opt/course/7/node.sh \
  || fail "node.sh must use kubectl top nodes"

grep -Eq 'kubectl[[:space:]]+top[[:space:]]+pods?' /opt/course/7/pod.sh \
  || fail "pod.sh must use kubectl top pods"

grep -q -- '--containers' /opt/course/7/pod.sh \
  || fail "pod.sh must use kubectl top pods --containers to show container usage"

kubectl top nodes >/dev/null 2>&1 \
  || fail "kubectl top nodes does not work; metrics-server is not ready"

echo "Validation passed"
