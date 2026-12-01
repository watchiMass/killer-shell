#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
F=/opt/course/14/cluster-info

[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"
grep -q '\[ANSWER\]' "$F" && fail "$F still contains [ANSWER] placeholders"

total="$(kubectl get nodes --no-headers | wc -l)"
controlplanes="$(kubectl get nodes -l node-role.kubernetes.io/control-plane --no-headers 2>/dev/null | wc -l)"
if [ "$controlplanes" -eq 0 ]; then
  controlplanes="$(kubectl get nodes -l node-role.kubernetes.io/master --no-headers 2>/dev/null | wc -l)"
fi
workers=$((total - controlplanes))

cidr=""
if [ -f /etc/kubernetes/manifests/kube-apiserver.yaml ]; then
  cidr="$(grep -o -- '--service-cluster-ip-range=[^" ]*' /etc/kubernetes/manifests/kube-apiserver.yaml | head -n1 | cut -d= -f2 || true)"
fi
if [ -z "$cidr" ]; then
  cidr="$(kubectl -n kube-system get pod -l component=kube-apiserver -o jsonpath='{.items[0].spec.containers[0].command[*]}' 2>/dev/null | tr ' ' '\n' | grep -o -- '--service-cluster-ip-range=.*' | head -n1 | cut -d= -f2 || true)"
fi

cni=""
for name in calico canal flannel cilium weave; do
  if kubectl get pods -n kube-system -o name 2>/dev/null | grep -qi "$name"; then
    cni="$name"
    break
  fi
done
if [ -z "$cni" ] && ls /etc/cni/net.d/* >/dev/null 2>&1; then
  if grep -qi 'calico' /etc/cni/net.d/* 2>/dev/null; then cni=calico
  elif grep -qi 'cilium' /etc/cni/net.d/* 2>/dev/null; then cni=cilium
  elif grep -qi 'flannel' /etc/cni/net.d/* 2>/dev/null; then cni=flannel
  elif grep -qi 'weave' /etc/cni/net.d/* 2>/dev/null; then cni=weave
  elif grep -qi 'canal' /etc/cni/net.d/* 2>/dev/null; then cni=canal
  fi
fi

cp_node="$(kubectl get nodes -l node-role.kubernetes.io/control-plane -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"
[ -n "$cp_node" ] || cp_node="$(kubectl get nodes -l node-role.kubernetes.io/master -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)"

command -v python3 >/dev/null 2>&1 || fail "python3 is required to validate the answers"

python3 - "$F" "$controlplanes" "$workers" "$cidr" "$cni" "$cp_node" <<'PY' || exit 1
import re
import sys

path, controlplanes, workers, cidr, cni, cp_node = sys.argv[1:7]
text = open(path).read()
answers = {}
for line in text.splitlines():
    match = re.match(r'^\s*([1-5])\s*:\s*(.*)$', line)
    if match:
        answers[int(match.group(1))] = match.group(2).strip()

for i in range(1, 6):
    if not answers.get(i):
        print(f"FAIL: answer {i} is missing", file=sys.stderr)
        sys.exit(1)

def count_in(value, expected):
    return str(expected) in re.findall(r'\d+', value)

if not count_in(answers[1], int(controlplanes)):
    print(f"FAIL: answer 1 must contain the controlplane count {controlplanes}", file=sys.stderr)
    sys.exit(1)
if not count_in(answers[2], int(workers)):
    print(f"FAIL: answer 2 must contain the worker count {workers}", file=sys.stderr)
    sys.exit(1)
if cidr and cidr not in answers[3]:
    print(f"FAIL: answer 3 must contain the Service CIDR {cidr}", file=sys.stderr)
    sys.exit(1)
if cni and cni.lower() not in answers[4].lower():
    print(f"FAIL: answer 4 must name the CNI {cni}", file=sys.stderr)
    sys.exit(1)
if '/etc/cni/net.d' not in answers[4] and '.conf' not in answers[4]:
    print("FAIL: answer 4 must give the CNI config location (e.g. /etc/cni/net.d)", file=sys.stderr)
    sys.exit(1)
if cp_node and cp_node not in answers[5]:
    print(f"FAIL: answer 5 must contain the static Pod suffix {cp_node}", file=sys.stderr)
    sys.exit(1)

print("Answers are correct")
PY

echo "Validation passed"
