#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

kubectl get pv safari-pv >/dev/null 2>&1 || fail "PersistentVolume safari-pv not found"

cap="$(kubectl get pv safari-pv -o jsonpath='{.spec.capacity.storage}')"
[ "$cap" = "2Gi" ] || fail "safari-pv capacity must be 2Gi (got ${cap:-<empty>})"

mode="$(kubectl get pv safari-pv -o jsonpath='{.spec.accessModes[0]}')"
[ "$mode" = "ReadWriteOnce" ] || fail "safari-pv accessMode must be ReadWriteOnce"

hp="$(kubectl get pv safari-pv -o jsonpath='{.spec.hostPath.path}')"
[ "$hp" = "/Volumes/Data" ] || fail "safari-pv hostPath must be /Volumes/Data (got ${hp:-<empty>})"

sc="$(kubectl get pv safari-pv -o jsonpath='{.spec.storageClassName}')"
[ -z "$sc" ] || fail "safari-pv must not define a storageClassName"

kubectl -n project-t230 get pvc safari-pvc >/dev/null 2>&1 || fail "PVC safari-pvc not found"

req="$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath='{.spec.resources.requests.storage}')"
[ "$req" = "2Gi" ] || fail "safari-pvc must request 2Gi (got ${req:-<empty>})"

pmode="$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath='{.spec.accessModes[0]}')"
[ "$pmode" = "ReadWriteOnce" ] || fail "safari-pvc accessMode must be ReadWriteOnce"

psc="$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath='{.spec.storageClassName}')"
[ -z "$psc" ] || fail "safari-pvc must not define a storageClassName"

phase="$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath='{.status.phase}')"
[ "$phase" = "Bound" ] || fail "safari-pvc must be Bound (got $phase)"

bound_to="$(kubectl -n project-t230 get pvc safari-pvc -o jsonpath='{.spec.volumeName}')"
[ "$bound_to" = "safari-pv" ] || fail "safari-pvc must be bound to safari-pv (got ${bound_to:-<empty>})"

kubectl -n project-t230 get deployment safari >/dev/null 2>&1 || fail "Deployment safari not found"

image="$(kubectl -n project-t230 get deployment safari -o jsonpath='{.spec.template.spec.containers[0].image}')"
[ "$image" = "httpd:2-alpine" ] || fail "Deployment safari must use image httpd:2-alpine (got $image)"

mount="$(kubectl -n project-t230 get deployment safari -o jsonpath='{.spec.template.spec.containers[0].volumeMounts[0].mountPath}')"
[ "$mount" = "/tmp/safari-data" ] || fail "Deployment safari must mount the volume at /tmp/safari-data (got ${mount:-<empty>})"

claim="$(kubectl -n project-t230 get deployment safari -o jsonpath='{.spec.template.spec.volumes[0].persistentVolumeClaim.claimName}')"
[ "$claim" = "safari-pvc" ] || fail "Deployment safari must use PVC safari-pvc (got ${claim:-<empty>})"

kubectl -n project-t230 rollout status deployment/safari --timeout=120s >/dev/null 2>&1 \
  || fail "Deployment safari is not available/ready"

echo "Validation passed"
