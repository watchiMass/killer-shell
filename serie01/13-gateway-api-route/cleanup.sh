#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/13-gateway-api-route"
kubectl delete namespace project-r500 --ignore-not-found >/dev/null 2>&1 || true
