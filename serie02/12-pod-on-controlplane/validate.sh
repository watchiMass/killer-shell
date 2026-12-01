#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n default get pod pod1 >/dev/null 2>&1 || fail "Pod pod1 not found in default"

image="$(kubectl -n default get pod pod1 -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "Pod pod1 must use image httpd:2-alpine (got $image)"

cname="$(kubectl -n default get pod pod1 -o jsonpath='{.spec.containers[0].name}')"
[ "$cname" = "pod1-container" ] || fail "Container must be named pod1-container (got ${cname:-<empty>})"

node="$(kubectl -n default get pod pod1 -o jsonpath='{.spec.nodeName}')"
[ "$node" = "controlplane" ] || fail "Pod pod1 must be scheduled on controlplane (got '${node:-<none>}')"

phase="$(kubectl -n default get pod pod1 -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "Pod pod1 is not Running (phase=$phase)"

BEFORE=/opt/course/12/node-labels-before.json
if [ -f "$BEFORE" ]; then
  command -v python3 >/dev/null 2>&1 || fail "python3 is required to verify node labels"
  kubectl get nodes -o json >/tmp/node-labels-after.json
  python3 - "$BEFORE" /tmp/node-labels-after.json <<'PY' || exit 1
import json
import sys

before = {n["metadata"]["name"]: n["metadata"].get("labels", {}) for n in json.load(open(sys.argv[1]))["items"]}
after = {n["metadata"]["name"]: n["metadata"].get("labels", {}) for n in json.load(open(sys.argv[2]))["items"]}

for name, labels in before.items():
    if after.get(name) != labels:
        print(f"FAIL: labels on node {name} changed; do not add new node labels", file=sys.stderr)
        sys.exit(1)
print("Node labels unchanged")
PY
fi

echo "Validation passed"
