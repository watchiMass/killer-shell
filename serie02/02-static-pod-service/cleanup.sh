#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/02-static-pod-service"
for f in /etc/kubernetes/manifests/*; do
  [ -f "$f" ] || continue
  grep -q 'name: my-static-pod' "$f" && rm -f "$f"
done
kubectl -n default delete service static-pod-service --ignore-not-found >/dev/null 2>&1 || true
