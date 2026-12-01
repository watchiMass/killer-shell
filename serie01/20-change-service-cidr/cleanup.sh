#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/20-change-service-cidr"
kubectl -n default delete pod check-ip --ignore-not-found >/dev/null 2>&1 || true
kubectl -n default delete service check-ip-service check-ip-service2 --ignore-not-found >/dev/null 2>&1 || true
