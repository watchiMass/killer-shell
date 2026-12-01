#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

R=/opt/course/16/resources.txt
C=/opt/course/16/crowded-namespace.txt

[ -f "$R" ] || fail "missing $R"
[ -s "$R" ] || fail "$R is empty"
[ -f "$C" ] || fail "missing $C"

command -v python3 >/dev/null 2>&1 || fail "python3 is required to validate the answers"

# Actual namespaced resource names and kinds.
kubectl api-resources --namespaced=true -o name > /tmp/ns-names.txt
kubectl api-resources --namespaced=true | awk 'NR>1 {print $1, $NF}' > /tmp/ns-names-kinds.txt

python3 - "$R" /tmp/ns-names.txt /tmp/ns-names-kinds.txt <<'PY' || exit 1
import sys

resources_file, names_file, kinds_file = sys.argv[1:4]

def base_name(name):
    return name.split('.')[0].strip().lower()

actual = {base_name(line) for line in open(names_file) if line.strip()}

kind_to_name = {}
for line in open(kinds_file):
    parts = line.split()
    if len(parts) >= 2:
        kind_to_name[parts[-1].strip().lower()] = base_name(parts[0])

user = set()
for line in open(resources_file):
    line = line.strip()
    if not line or line.upper().startswith('NAME'):
        continue
    token = line.split()[0].strip(',').lower()
    token = base_name(token)
    user.add(kind_to_name.get(token, token))

missing = sorted(actual - user)
extra = sorted(user - actual)
if missing:
    print("FAIL: missing namespaced resources: " + ", ".join(missing[:20]), file=sys.stderr)
    sys.exit(1)
if extra:
    print("FAIL: unknown resources listed: " + ", ".join(extra[:20]), file=sys.stderr)
    sys.exit(1)
print("Resource list is correct")
PY

max_ns=""
max_count=-1
for ns in $(kubectl get namespaces -o jsonpath='{.items[*].metadata.name}'); do
  case "$ns" in
    project-*) ;;
    *) continue ;;
  esac
  count="$(kubectl -n "$ns" get roles --no-headers 2>/dev/null | wc -l)"
  if [ "$count" -gt "$max_count" ]; then
    max_ns="$ns"
    max_count="$count"
  fi
done

[ -n "$max_ns" ] || fail "no project-* Namespace with Roles found"

grep -q "$max_ns" "$C" || fail "$C must contain the Namespace $max_ns"
grep -Eq "(^|[^0-9])$max_count([^0-9]|$)" "$C" \
  || fail "$C must contain the Role count $max_count for $max_ns"

echo "Validation passed"
