#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/04-ready-if-service-ready"
kubectl -n default delete pod ready-if-service-ready am-i-ready --ignore-not-found >/dev/null 2>&1 || true
kubectl -n default delete service service-am-i-ready --ignore-not-found >/dev/null 2>&1 || true
