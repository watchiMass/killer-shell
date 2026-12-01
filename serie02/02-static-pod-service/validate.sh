#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

POD=my-static-pod-controlplane
kubectl -n default get pod "$POD" >/dev/null 2>&1 \
  || fail "static Pod $POD not found; is the static Pod manifest valid?"

owner="$(kubectl -n default get pod "$POD" -o jsonpath='{.metadata.ownerReferences[0].kind}')"
[ "$owner" = "Node" ] || fail "$POD is not a static Pod (ownerReference kind is ${owner:-<empty>})"

image="$(kubectl -n default get pod "$POD" -o jsonpath='{.spec.containers[0].image}')"
[ "$image" = "nginx:1-alpine" ] || fail "static Pod must use image nginx:1-alpine (got $image)"

cpu="$(kubectl -n default get pod "$POD" -o jsonpath='{.spec.containers[0].resources.requests.cpu}')"
mem="$(kubectl -n default get pod "$POD" -o jsonpath='{.spec.containers[0].resources.requests.memory}')"
[ "$cpu" = "10m" ] || fail "static Pod must request 10m CPU (got ${cpu:-<empty>})"
[ "$mem" = "20Mi" ] || fail "static Pod must request 20Mi memory (got ${mem:-<empty>})"

phase="$(kubectl -n default get pod "$POD" -o jsonpath='{.status.phase}')"
[ "$phase" = "Running" ] || fail "static Pod $POD is not Running (phase=$phase)"

kubectl -n default get service static-pod-service >/dev/null 2>&1 \
  || fail "Service static-pod-service not found"

type="$(kubectl -n default get svc static-pod-service -o jsonpath='{.spec.type}')"
[ "$type" = "NodePort" ] || fail "Service static-pod-service must be of type NodePort (got $type)"

port="$(kubectl -n default get svc static-pod-service -o jsonpath='{.spec.ports[0].port}')"
[ "$port" = "80" ] || fail "Service static-pod-service must expose port 80 (got ${port:-<empty>})"

endpoints="$(kubectl -n default get endpoints static-pod-service -o jsonpath='{.subsets[0].addresses[0].ip}' 2>/dev/null || true)"
[ -n "$endpoints" ] || fail "Service static-pod-service has no Endpoint; check its selector"

node_port="$(kubectl -n default get svc static-pod-service -o jsonpath='{.spec.ports[0].nodePort}')"
body=""
for _ in $(seq 1 15); do
  body="$(curl -s --max-time 3 "http://172.30.1.2:$node_port" 2>/dev/null || true)"
  printf '%s' "$body" | grep -qi 'nginx' && break
  sleep 2
done
printf '%s' "$body" | grep -qi 'nginx' \
  || fail "could not reach the static Pod via NodePort $node_port on 172.30.1.2"

echo "Validation passed"
