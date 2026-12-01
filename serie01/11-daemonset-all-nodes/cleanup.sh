#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/11-daemonset-all-nodes"
kubectl delete namespace project-tiger --ignore-not-found >/dev/null 2>&1 || true
