#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/p2
kubectl create namespace project-hamster --dry-run=client -o yaml | kubectl apply -f - >/dev/null
ssh -o StrictHostKeyChecking=no node01 'mkdir -p /opt/course/p2' >/dev/null 2>&1 || true
