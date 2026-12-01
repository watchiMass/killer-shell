#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/2
cat >/opt/course/2/cluster-issuer.yaml <<'EOF'
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: selfsigned
spec:
  selfSigned: {}
EOF

# The exercise asks the candidate to install the chart. Make the repository
# available so the task focuses on Helm usage instead of repo plumbing.
if command -v helm >/dev/null 2>&1; then
  helm repo add jetstack https://charts.jetstack.io >/dev/null 2>&1 || true
  helm repo update >/dev/null 2>&1 || true
else
  echo "WARNING: helm is not installed; install it before starting this exercise" >&2
fi
