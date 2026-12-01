#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/10-rbac-serviceaccount"
kubectl delete namespace project-hamster --ignore-not-found >/dev/null 2>&1 || true
