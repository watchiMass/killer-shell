#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/10-dynamic-pv-pvc"
kubectl -n default delete job backup --ignore-not-found >/dev/null 2>&1 || true
for pvc in $(kubectl -n default get pvc -o jsonpath='{range .items[?(@.spec.storageClassName=="local-backup")]}{.metadata.name}{"\n"}{end}' 2>/dev/null || true); do
  kubectl -n default delete pvc "$pvc" --ignore-not-found >/dev/null 2>&1 || true
done
kubectl delete storageclass local-backup --ignore-not-found >/dev/null 2>&1 || true
for pv in $(kubectl get pv -o jsonpath='{range .items[?(@.spec.storageClassName=="local-backup")]}{.metadata.name}{"\n"}{end}' 2>/dev/null || true); do
  kubectl delete pv "$pv" --ignore-not-found >/dev/null 2>&1 || true
done
