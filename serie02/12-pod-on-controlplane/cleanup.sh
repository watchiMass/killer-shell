#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/12-pod-on-controlplane"
kubectl -n default delete pod pod1 --ignore-not-found >/dev/null 2>&1 || true
