#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n default get pod multi-container-playground >/dev/null 2>&1 \
  || fail "Pod multi-container-playground not found"

kubectl -n default wait --for=condition=Ready pod/multi-container-playground --timeout=90s >/dev/null 2>&1 \
  || fail "Pod multi-container-playground is not Ready"

pod_json="$(kubectl -n default get pod multi-container-playground -o json)"
command -v python3 >/dev/null 2>&1 || fail "python3 is required to validate the Pod"

python3 - "$pod_json" <<'PY' || exit 1
import json
import sys

pod = json.loads(sys.argv[1])
spec = pod["spec"]
containers = {c["name"]: c for c in spec.get("containers", [])}

for name in ("c1", "c2", "c3"):
    if name not in containers:
        print(f"FAIL: container {name} is missing", file=sys.stderr)
        sys.exit(1)

if containers["c1"].get("image") != "nginx:1-alpine":
    print("FAIL: c1 must use nginx:1-alpine", file=sys.stderr)
    sys.exit(1)
if containers["c2"].get("image") != "busybox:1":
    print("FAIL: c2 must use busybox:1", file=sys.stderr)
    sys.exit(1)
if containers["c3"].get("image") != "busybox:1":
    print("FAIL: c3 must use busybox:1", file=sys.stderr)
    sys.exit(1)

env = {e.get("name"): e for e in containers["c1"].get("env", [])}
node_env = env.get("MY_NODE_NAME", {})
field = (node_env.get("valueFrom") or {}).get("fieldRef") or {}
if field.get("fieldPath") != "spec.nodeName":
    print("FAIL: c1 must expose MY_NODE_NAME from fieldRef spec.nodeName", file=sys.stderr)
    sys.exit(1)

def cmd_text(container):
    return " ".join(container.get("command", []) + container.get("args", []))

if "date" not in cmd_text(containers["c2"]) or "sleep 1" not in cmd_text(containers["c2"]):
    print("FAIL: c2 must run date in a loop with sleep 1", file=sys.stderr)
    sys.exit(1)
if "date.log" not in cmd_text(containers["c2"]):
    print("FAIL: c2 must write to date.log", file=sys.stderr)
    sys.exit(1)
if "tail -f" not in cmd_text(containers["c3"]):
    print("FAIL: c3 must run tail -f on date.log", file=sys.stderr)
    sys.exit(1)
if "date.log" not in cmd_text(containers["c3"]):
    print("FAIL: c3 must follow date.log", file=sys.stderr)
    sys.exit(1)

empty_dirs = {v.get("name") for v in spec.get("volumes", []) if "emptyDir" in v}
if not empty_dirs:
    print("FAIL: the Pod must use an emptyDir volume", file=sys.stderr)
    sys.exit(1)

# All three containers must mount a common emptyDir.
common = None
for c in containers.values():
    mounted = {m.get("name") for m in c.get("volumeMounts", [])}
    common = mounted if common is None else (common & mounted)
if not (common & empty_dirs):
    print("FAIL: the emptyDir volume must be mounted into c1, c2 and c3", file=sys.stderr)
    sys.exit(1)

print("Pod structure is correct")
PY

sleep 3
logs="$(kubectl -n default logs multi-container-playground -c c3 --tail=5 2>/dev/null || true)"
printf '%s\n' "$logs" | grep -Eq '[0-9]{1,2}:[0-9]{2}:[0-9]{2}' \
  || fail "container c3 logs do not show dates written by c2"

echo "Validation passed"
