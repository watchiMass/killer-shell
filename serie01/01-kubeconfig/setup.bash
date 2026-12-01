#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/1
cat >/opt/course/1/kubeconfig <<'EOF'
apiVersion: v1
kind: Config
clusters:
- name: lab-cluster
  cluster:
    server: https://127.0.0.1:6443
    insecure-skip-tls-verify: true
users:
- name: account-0027
  user:
    client-certificate-data: TElBIENFUlRJRklDQVRF
contexts:
- name: context-a
  context: {cluster: lab-cluster, user: account-0027}
- name: context-b
  context: {cluster: lab-cluster, user: account-0027}
current-context: context-b
EOF
