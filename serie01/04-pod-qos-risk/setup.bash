#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/4
kubectl create namespace project-c13 --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat <<'EOF' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: best-effort-a
  namespace: project-c13
spec:
  containers:
  - name: nginx
    image: nginx:1-alpine
---
apiVersion: v1
kind: Pod
metadata:
  name: best-effort-b
  namespace: project-c13
spec:
  containers:
  - name: nginx
    image: nginx:1-alpine
---
apiVersion: v1
kind: Pod
metadata:
  name: burstable-a
  namespace: project-c13
spec:
  containers:
  - name: nginx
    image: nginx:1-alpine
    resources:
      requests:
        cpu: 50m
        memory: 64Mi
      limits:
        cpu: 100m
        memory: 128Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: guaranteed-a
  namespace: project-c13
spec:
  containers:
  - name: nginx
    image: nginx:1-alpine
    resources:
      requests:
        cpu: 100m
        memory: 128Mi
      limits:
        cpu: 100m
        memory: 128Mi
EOF

kubectl -n project-c13 wait --for=condition=Ready pod --all --timeout=180s >/dev/null 2>&1 || true
