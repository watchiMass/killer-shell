#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/6
kubectl create namespace project-t230 --dry-run=client -o yaml | kubectl apply -f - >/dev/null

# The PV uses hostPath /Volumes/Data; make sure the directory exists on both nodes.
mkdir -p /Volumes/Data
ssh -o StrictHostKeyChecking=no node01 'mkdir -p /Volumes/Data' >/dev/null 2>&1 || true
