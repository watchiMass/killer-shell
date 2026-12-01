#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie01/16-coredns-custom-domain"
if [ -f /opt/course/16/coredns_backup.yaml ]; then
  kubectl apply -f /opt/course/16/coredns_backup.yaml >/dev/null 2>&1 || true
fi
