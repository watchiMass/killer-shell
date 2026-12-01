#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=project-snake
NP=np-backend

kubectl -n "$NS" get networkpolicy "$NP" >/dev/null 2>&1 \
  || fail "NetworkPolicy $NP not found in $NS"

np_json="$(kubectl -n "$NS" get networkpolicy "$NP" -o json)"
command -v python3 >/dev/null 2>&1 || fail "python3 is required to validate the NetworkPolicy"

python3 - "$np_json" <<'PY' || exit 1
import json
import sys

np = json.loads(sys.argv[1])
spec = np.get("spec", {})
selector = (spec.get("podSelector") or {}).get("matchLabels") or {}
policy_types = spec.get("policyTypes") or []

if selector.get("app") != "backend":
    print("FAIL: podSelector must match app=backend", file=sys.stderr)
    sys.exit(1)

if "Egress" not in policy_types:
    print("FAIL: policyTypes must include Egress", file=sys.stderr)
    sys.exit(1)

def rule_targets(rule):
    for peer in rule.get("to") or []:
        labels = (peer.get("podSelector") or {}).get("matchLabels") or {}
        if labels:
            yield labels

def rule_ports(rule):
    for port in rule.get("ports") or []:
        yield port.get("port"), port.get("protocol", "TCP")

allow_db1 = False
allow_db2 = False
allow_all = False

for rule in spec.get("egress") or []:
    targets = list(rule_targets(rule))
    ports = list(rule_ports(rule))

    if not targets and not ports:
        allow_all = True
        continue
    if targets and not ports:
        print("FAIL: an egress rule to db1/db2 must restrict the port", file=sys.stderr)
        sys.exit(1)
    if ports and not targets:
        print("FAIL: an egress rule with ports must restrict the destination Pods", file=sys.stderr)
        sys.exit(1)

    for labels in targets:
        for port, proto in ports:
            app = labels.get("app")
            port_i = int(port or 0)
            if app not in ("db1", "db2"):
                print(f"FAIL: policy allows traffic to app={app}", file=sys.stderr)
                sys.exit(1)
            if port_i not in (1111, 2222):
                print(f"FAIL: policy allows traffic to port {port_i}", file=sys.stderr)
                sys.exit(1)
            if (app == "db1" and port_i != 1111) or (app == "db2" and port_i != 2222):
                print("FAIL: db1 must only be reachable on 1111 and db2 on 2222", file=sys.stderr)
                sys.exit(1)
            if proto != "TCP":
                print("FAIL: the allowed ports must use TCP", file=sys.stderr)
                sys.exit(1)
            if app == "db1":
                allow_db1 = True
            if app == "db2":
                allow_db2 = True

if allow_all:
    print("FAIL: an empty egress rule allows all traffic", file=sys.stderr)
    sys.exit(1)
if not allow_db1:
    print("FAIL: missing egress rule backend -> app=db1 on port 1111/TCP", file=sys.stderr)
    sys.exit(1)
if not allow_db2:
    print("FAIL: missing egress rule backend -> app=db2 on port 2222/TCP", file=sys.stderr)
    sys.exit(1)

print("NetworkPolicy rules are correct")
PY

# Connectivity checks only make sense when the CNI enforces NetworkPolicies.
if kubectl get pods -n kube-system -o name 2>/dev/null | grep -Eq 'calico|canal|cilium|weave'; then
  db1_ip="$(kubectl -n "$NS" get pod db1-1 -o jsonpath='{.status.podIP}')"
  db2_ip="$(kubectl -n "$NS" get pod db2-1 -o jsonpath='{.status.podIP}')"
  vault_ip="$(kubectl -n "$NS" get pod vault-1 -o jsonpath='{.status.podIP}')"

  for _ in $(seq 1 15); do
    body="$(kubectl -n "$NS" exec backend-1 -- curl -s --max-time 3 "http://$db1_ip:1111" 2>/dev/null || true)"
    [ "$body" = "ok" ] && break
    sleep 2
  done
  [ "$body" = "ok" ] || fail "backend-1 cannot reach db1-1 on port 1111"

  body="$(kubectl -n "$NS" exec backend-1 -- curl -s --max-time 3 "http://$db2_ip:2222" 2>/dev/null || true)"
  [ "$body" = "ok" ] || fail "backend-1 cannot reach db2-1 on port 2222"

  if kubectl -n "$NS" exec backend-1 -- curl -s --max-time 3 "http://$vault_ip:3333" >/dev/null 2>&1; then
    fail "backend-1 can still reach vault-1 on port 3333"
  fi

  if kubectl -n "$NS" exec backend-1 -- curl -s --max-time 3 "http://$db1_ip:2222" >/dev/null 2>&1; then
    fail "backend-1 can reach db1-1 on the non-allowed port 2222"
  fi
else
  echo "WARNING: the CNI does not appear to enforce NetworkPolicies; connectivity checks skipped"
fi

echo "Validation passed"
