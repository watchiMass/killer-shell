#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/03-scale-statefulset"
kubectl delete namespace project-h800 --ignore-not-found >/dev/null 2>&1 || true
