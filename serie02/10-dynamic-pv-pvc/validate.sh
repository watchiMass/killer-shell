#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }
NS=default

kubectl get storageclass local-backup >/dev/null 2>&1 \
  || fail "StorageClass local-backup not found"

prov="$(kubectl get storageclass local-backup -o jsonpath='{.provisioner}')"
[ "$prov" = "rancher.io/local-path" ] \
  || fail "local-backup provisioner must be rancher.io/local-path (got ${prov:-<empty>})"

reclaim="$(kubectl get storageclass local-backup -o jsonpath='{.reclaimPolicy}')"
[ "$reclaim" = "Retain" ] \
  || fail "local-backup reclaimPolicy must be Retain (got ${reclaim:-<empty>})"

bind="$(kubectl get storageclass local-backup -o jsonpath='{.volumeBindingMode}')"
[ "$bind" = "WaitForFirstConsumer" ] \
  || fail "local-backup volumeBindingMode must be WaitForFirstConsumer (got ${bind:-<empty>})"

kubectl -n "$NS" get job backup >/dev/null 2>&1 || fail "Job backup not found in $NS"
succeeded="$(kubectl -n "$NS" get job backup -o jsonpath='{.status.succeeded}')"
[ "${succeeded:-0}" -ge 1 ] || fail "Job backup has not completed successfully"

pvc="$(kubectl -n "$NS" get pvc -o jsonpath='{range .items[?(@.spec.storageClassName=="local-backup")]}{.metadata.name}{"\n"}{end}' | head -n1)"
[ -n "$pvc" ] || fail "no PVC using StorageClass local-backup found in $NS"

req="$(kubectl -n "$NS" get pvc "$pvc" -o jsonpath='{.spec.resources.requests.storage}')"
[ "$req" = "50Mi" ] || fail "PVC $pvc must request 50Mi (got ${req:-<empty>})"

phase="$(kubectl -n "$NS" get pvc "$pvc" -o jsonpath='{.status.phase}')"
[ "$phase" = "Bound" ] || fail "PVC $pvc must be Bound (got $phase)"

pv="$(kubectl -n "$NS" get pvc "$pvc" -o jsonpath='{.spec.volumeName}')"
[ -n "$pv" ] || fail "PVC $pvc is not bound to a PV"

pv_reclaim="$(kubectl get pv "$pv" -o jsonpath='{.spec.persistentVolumeReclaimPolicy}')"
[ "$pv_reclaim" = "Retain" ] || fail "PV $pv must have reclaim policy Retain (got ${pv_reclaim:-<empty>})"

claim="$(kubectl -n "$NS" get job backup -o jsonpath='{range .spec.template.spec.volumes[*]}{.persistentVolumeClaim.claimName}{"\n"}{end}' | sed '/^$/d' | head -n1)"
[ "$claim" = "$pvc" ] || fail "Job backup must use PVC $pvc (got ${claim:-<empty>})"

echo "Validation passed"
