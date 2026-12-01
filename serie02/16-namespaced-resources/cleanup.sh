#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/16-namespaced-resources"
kubectl delete namespace project-alpha project-beta project-gamma --ignore-not-found >/dev/null 2>&1 || true
