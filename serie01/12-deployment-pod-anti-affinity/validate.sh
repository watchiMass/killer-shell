#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

NS=project-tiger
D=deploy-important

kubectl -n "$NS" get deployment "$D" >/dev/null 2>&1 || fail "Deployment $D not found in $NS"

replicas="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.replicas}')"
[ "$replicas" = "2" ] || fail "Deployment must have 2 replicas (got ${replicas:-<empty>})"

lid="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.metadata.labels.id}')"
[ "$lid" = "very-important" ] || fail "Deployment must have label id=very-important"

tlid="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.metadata.labels.id}')"
[ "$tlid" = "very-important" ] || fail "Pod template must have label id=very-important"

c1="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.spec.containers[0].name}')"
i1="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.spec.containers[0].image}')"
c2="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.spec.containers[1].name}')"
i2="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.spec.containers[1].image}')"

[ "$c1" = "container1" ] && [ "$i1" = "nginx:1-alpine" ] \
  || fail "First container must be container1 with image nginx:1-alpine"
[ "$c2" = "container2" ] && [ "$i2" = "registry.k8s.io/pause:3.10" ] \
  || fail "Second container must be container2 with image registry.k8s.io/pause:3.10"

affinity="$(kubectl -n "$NS" get deploy "$D" -o jsonpath='{.spec.template.spec.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution[0]}')"
[ -n "$affinity" ] || fail "Deployment must use requiredDuringSchedulingIgnoredDuringExecution pod anti-affinity"
echo "$affinity" | grep -q 'kubernetes.io/hostname' \
  || fail "Pod anti-affinity must use topologyKey kubernetes.io/hostname"
echo "$affinity" | grep -q 'very-important' \
  || fail "Pod anti-affinity labelSelector must match id=very-important"

pods="$(kubectl -n "$NS" get pods -l id=very-important --no-headers 2>/dev/null | wc -l)"
[ "$pods" -eq 2 ] || fail "expected 2 Pods with label id=very-important, found $pods"

kubectl -n "$NS" wait --for=condition=Ready pod -l id=very-important --timeout=120s >/dev/null 2>&1 \
  || fail "not all deploy-important Pods are Ready"

nodes="$(kubectl -n "$NS" get pods -l id=very-important -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' | sed '/^$/d' | sort -u | wc -l)"
[ "$nodes" -eq 2 ] || fail "the two Pods must run on two different nodes (found $nodes distinct nodes)"

echo "Validation passed"
