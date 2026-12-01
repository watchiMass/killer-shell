#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/17-containerd-pod-info"
kubectl delete namespace project-tiger --ignore-not-found >/dev/null 2>&1 || true
