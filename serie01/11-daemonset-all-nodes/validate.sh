#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=project-tiger
DS=ds-important

kubectl -n "$NS" get daemonset "$DS" >/dev/null 2>&1 || fail "DaemonSet $DS not found in $NS"

image="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.spec.template.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "DaemonSet must use image httpd:2-alpine (got $image)"

id="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.metadata.labels.id}')"
uuid="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.metadata.labels.uuid}')"
[ "$id" = "ds-important" ] || fail "DaemonSet label id must be ds-important (got ${id:-<empty>})"
[ "$uuid" = "18426a0b-5f59-4e10-923f-c0e078e82462" ] || fail "DaemonSet label uuid is incorrect (got ${uuid:-<empty>})"

tid="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.spec.template.metadata.labels.id}')"
tuuid="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.spec.template.metadata.labels.uuid}')"
[ "$tid" = "ds-important" ] || fail "Pod template label id must be ds-important"
[ "$tuuid" = "18426a0b-5f59-4e10-923f-c0e078e82462" ] || fail "Pod template label uuid is incorrect"

cpu="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}')"
mem="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.spec.template.spec.containers[0].resources.requests.memory}')"
[ "$cpu" = "10m" ] || fail "CPU request must be 10m (got ${cpu:-<empty>})"
[ "$mem" = "10Mi" ] || fail "Memory request must be 10Mi (got ${mem:-<empty>})"

nodes="$(kubectl get nodes --no-headers | wc -l)"
desired="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.status.desiredNumberScheduled}')"
ready="$(kubectl -n "$NS" get ds "$DS" -o jsonpath='{.status.numberReady}')"

[ "$desired" -eq "$nodes" ] \
  || fail "DaemonSet must run on all $nodes nodes (desired=$desired)"
[ "$ready" -eq "$nodes" ] \
  || fail "DaemonSet Pods are not Ready on all $nodes nodes (ready=$ready)"

echo "Validation passed"
