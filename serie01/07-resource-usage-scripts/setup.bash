#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/7

# Install metrics-server if it is not already present. The exercise assumes it.
if ! kubectl -n kube-system get deployment metrics-server >/dev/null 2>&1; then
  kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml >/dev/null 2>&1 || true
  kubectl -n kube-system patch deployment metrics-server --type=json \
    -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"},{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-preferred-address-types=InternalIP"}]' >/dev/null 2>&1 || true
fi

if kubectl -n kube-system get deployment metrics-server >/dev/null 2>&1; then
  kubectl -n kube-system rollout status deployment/metrics-server --timeout=180s >/dev/null 2>&1 || true
  for _ in $(seq 1 60); do
    kubectl top nodes >/dev/null 2>&1 && break
    sleep 2
  done
fi
