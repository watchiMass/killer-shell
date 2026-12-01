#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/09-manual-scheduling"
kubectl -n default delete pod manual-schedule manual-schedule2 --ignore-not-found >/dev/null 2>&1 || true
