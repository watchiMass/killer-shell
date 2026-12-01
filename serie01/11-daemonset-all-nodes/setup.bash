#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/11
kubectl create namespace project-tiger --dry-run=client -o yaml | kubectl apply -f - >/dev/null
