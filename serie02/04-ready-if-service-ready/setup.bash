#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/4

cat <<'EOF' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Service
metadata:
  name: service-am-i-ready
  namespace: default
spec:
  selector:
    id: cross-server-ready
  ports:
  - port: 80
    targetPort: 80
EOF
