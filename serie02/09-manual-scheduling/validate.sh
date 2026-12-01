#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl -n default get pod manual-schedule >/dev/null 2>&1 \
  || fail "Pod manual-schedule not found"

image="$(kubectl -n default get pod manual-schedule -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "manual-schedule must use httpd:2-alpine (got $image)"

node="$(kubectl -n default get pod manual-schedule -o jsonpath='{.spec.nodeName}')"
[ "$node" = "controlplane" ] || fail "manual-schedule must be manually scheduled on controlplane (got '${node:-<none>}')"

phase="$(kubectl -n default get pod manual-schedule -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "manual-schedule is not Running (phase=$phase)"

[ -f /etc/kubernetes/manifests/kube-scheduler.yaml ] \
  || fail "kube-scheduler static Pod manifest is not back at /etc/kubernetes/manifests/kube-scheduler.yaml"

kubectl -n kube-system get pod -l component=kube-scheduler >/dev/null 2>&1 \
  || fail "kube-scheduler Pod not found in kube-system"
kubectl -n kube-system wait --for=condition=Ready pod -l component=kube-scheduler --timeout=90s >/dev/null 2>&1 \
  || fail "kube-scheduler is not Ready"

kubectl -n default get pod manual-schedule2 >/dev/null 2>&1 \
  || fail "Pod manual-schedule2 not found"

image2="$(kubectl -n default get pod manual-schedule2 -o jsonpath='{.spec.containers[0].image}')"
[ "$image2" = "httpd:2-alpine" ] || fail "manual-schedule2 must use httpd:2-alpine (got $image2)"

node2="$(kubectl -n default get pod manual-schedule2 -o jsonpath='{.spec.nodeName}')"
[ -n "$node2" ] || fail "manual-schedule2 was not scheduled by the kube-scheduler"

phase2="$(kubectl -n default get pod manual-schedule2 -o jsonpath='{.status.phase}')"
[ "$phase2" = "Running" ] || fail "manual-schedule2 is not Running (phase=$phase2)"

echo "Validation passed"
