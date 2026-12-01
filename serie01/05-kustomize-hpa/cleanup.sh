#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/05-kustomize-hpa"
kubectl delete namespace api-gateway-staging api-gateway-prod --ignore-not-found >/dev/null 2>&1 || true
