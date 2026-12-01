#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/04-pod-qos-risk"
kubectl delete namespace project-c13 --ignore-not-found >/dev/null 2>&1 || true
