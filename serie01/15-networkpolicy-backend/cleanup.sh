#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/15-networkpolicy-backend"
kubectl delete namespace project-snake --ignore-not-found >/dev/null 2>&1 || true
