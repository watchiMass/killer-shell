#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/06-pv-pvc-deployment"
kubectl delete namespace project-t230 --ignore-not-found >/dev/null 2>&1 || true
kubectl delete pv safari-pv --ignore-not-found >/dev/null 2>&1 || true
