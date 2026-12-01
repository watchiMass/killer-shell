#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
D=/opt/course/15

[ -f "$D/cluster_events.sh" ] || fail "missing $D/cluster_events.sh"
grep -Eq 'kubectl[[:space:]]+get[[:space:]]+events' "$D/cluster_events.sh" \
  || fail "cluster_events.sh must use kubectl get events"
grep -Eq -- '--sort-by[= ]+'"'"'?\.metadata\.creationTimestamp' "$D/cluster_events.sh" \
  || fail "cluster_events.sh must sort by .metadata.creationTimestamp"
grep -Eq -- '(-A|--all-namespaces)' "$D/cluster_events.sh" \
  || fail "cluster_events.sh must query all Namespaces"

read_log() {
  local name="$1"
  if [ -f "$D/$name" ]; then
    cat "$D/$name"
  elif ssh -o StrictHostKeyChecking=no node01 "test -f $D/$name" >/dev/null 2>&1; then
    ssh -o StrictHostKeyChecking=no node01 "cat $D/$name"
  fi
}

pod_log="$(read_log pod_kill.log)"
[ -n "$pod_log" ] || fail "missing or empty $D/pod_kill.log (checked controlplane and node01)"
printf '%s\n' "$pod_log" | grep -Eqi 'kube-proxy|killing|started|created' \
  || fail "pod_kill.log does not look like events caused by deleting the kube-proxy Pod"

container_log="$(read_log container_kill.log)"
[ -n "$container_log" ] || fail "missing or empty $D/container_kill.log (checked controlplane and node01)"
printf '%s\n' "$container_log" | grep -Eqi 'kube-proxy|killing|started|created' \
  || fail "container_kill.log does not look like events caused by killing the container"

echo "Validation passed"
