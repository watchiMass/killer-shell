#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=project-r500
ROUTE=traffic-director

kubectl -n "$NS" get httproute "$ROUTE" >/dev/null 2>&1 \
  || fail "HTTPRoute $ROUTE not found in $NS"

parent="$(kubectl -n "$NS" get httproute "$ROUTE" -o jsonpath='{.spec.parentRefs[0].name}')"
[ "$parent" = "r500-gateway" ] \
  || fail "HTTPRoute must attach to Gateway r500-gateway (got ${parent:-<empty>})"

route_json="$(kubectl -n "$NS" get httproute "$ROUTE" -o json)"

command -v python3 >/dev/null 2>&1 \
  || fail "python3 is required to validate the HTTPRoute rules"

python3 - "$route_json" <<'PY' || exit 1
import json
import sys

route = json.loads(sys.argv[1])
rules = route.get("spec", {}).get("rules", [])

def path_of(rule):
    for match in rule.get("matches", []) or []:
        value = (match.get("path") or {}).get("value")
        if value:
            return value
    return None

def backend_of(rule):
    refs = rule.get("backendRefs") or []
    return refs[0].get("name") if refs else None

def has_mobile_header(rule):
    for match in rule.get("matches", []) or []:
        for header in match.get("headers", []) or []:
            if header.get("name", "").lower() == "user-agent" \
               and header.get("value") == "mobile" \
               and header.get("type", "Exact") == "Exact":
                return True
    return False

ok_desktop = any(path_of(r) == "/desktop" and backend_of(r) == "desktop" for r in rules)
ok_mobile = any(path_of(r) == "/mobile" and backend_of(r) == "mobile" for r in rules)
ok_auto_mobile = any(
    path_of(r) == "/auto" and has_mobile_header(r) and backend_of(r) == "mobile"
    for r in rules
)
ok_auto_default = any(
    path_of(r) == "/auto" and not has_mobile_header(r) and backend_of(r) == "desktop"
    for r in rules
)

missing = []
if not ok_desktop:
    missing.append("/desktop -> desktop")
if not ok_mobile:
    missing.append("/mobile -> mobile")
if not ok_auto_mobile:
    missing.append("/auto + User-Agent: mobile -> mobile")
if not ok_auto_default:
    missing.append("/auto (default) -> desktop")

if missing:
    print("FAIL: HTTPRoute is missing rules: " + ", ".join(missing), file=sys.stderr)
    sys.exit(1)

print("HTTPRoute rules are correct")
PY

# Traffic checks. Allow a short warm-up for the controller/endpoints.
check() {
  local path="$1" ua="$2" expected="$3"
  local body=""
  for _ in $(seq 1 20); do
    if [ -n "$ua" ]; then
      body="$(curl -s --max-time 3 -H 'Host: r500.gateway' -H "User-Agent: $ua" "http://172.30.1.2:30080$path" 2>/dev/null || true)"
    else
      body="$(curl -s --max-time 3 -H 'Host: r500.gateway' "http://172.30.1.2:30080$path" 2>/dev/null || true)"
    fi
    body="$(printf '%s' "$body" | tr -d '\r\n')"
    [ "$body" = "$expected" ] && return 0
    sleep 2
  done
  fail "GET $path (User-Agent: ${ua:-default}) returned '${body:-<empty>}', expected '$expected'"
}

check /desktop "" desktop
check /mobile "" mobile
check /auto "mobile" mobile
check /auto "" desktop

echo "Validation passed"
