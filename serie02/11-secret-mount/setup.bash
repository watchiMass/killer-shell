#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/11
cat >/opt/course/11/secret1.yaml <<'EOF'
apiVersion: v1
kind: Secret
metadata:
  name: secret1
  namespace: secret
stringData:
  token: lab-token
EOF
