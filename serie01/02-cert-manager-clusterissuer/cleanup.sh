#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/02-cert-manager-clusterissuer"
helm -n cert-manager uninstall cert-manager >/dev/null 2>&1 || true
kubectl delete clusterissuer selfsigned --ignore-not-found >/dev/null 2>&1 || true
kubectl delete namespace cert-manager --ignore-not-found >/dev/null 2>&1 || true
