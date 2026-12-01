#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/19-kube-proxy-iptables"
kubectl delete namespace project-hamster --ignore-not-found >/dev/null 2>&1 || true
