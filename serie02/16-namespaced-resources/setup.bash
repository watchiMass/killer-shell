#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/16

kubectl create namespace project-alpha --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl create namespace project-beta  --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl create namespace project-gamma --dry-run=client -o yaml | kubectl apply -f - >/dev/null

for i in 1 2 3; do
  kubectl -n project-alpha create role "role-a$i" --verb=get --resource=pods --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done
for i in 1 2 3 4 5 6 7; do
  kubectl -n project-beta create role "role-b$i" --verb=get --resource=pods --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done
kubectl -n project-gamma create role role-c1 --verb=get --resource=pods --dry-run=client -o yaml | kubectl apply -f - >/dev/null
