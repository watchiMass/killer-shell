#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/13-multi-container-volume"
kubectl -n default delete pod multi-container-playground --ignore-not-found >/dev/null 2>&1 || true
