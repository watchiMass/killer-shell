#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/09-api-from-pod"
kubectl delete namespace project-swan --ignore-not-found >/dev/null 2>&1 || true
