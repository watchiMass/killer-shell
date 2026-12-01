#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/01-dns-fqdn"
kubectl delete namespace lima-control lima-workload --ignore-not-found >/dev/null 2>&1 || true
