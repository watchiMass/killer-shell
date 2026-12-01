#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/11-secret-mount"
kubectl delete namespace secret --ignore-not-found >/dev/null 2>&1 || true
