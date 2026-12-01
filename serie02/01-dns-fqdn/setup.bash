#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/1
kubectl create namespace lima-control --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl create namespace lima-workload --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat <<'EOF' | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Service
metadata:
  name: department
  namespace: lima-workload
spec:
  clusterIP: None
  selector:
    app: department
  ports:
  - port: 80
---
apiVersion: v1
kind: Pod
metadata:
  name: section100
  namespace: lima-workload
  labels:
    app: department
spec:
  hostname: section100
  subdomain: department
  containers:
  - name: nginx
    image: nginx:1-alpine
    ports:
    - containerPort: 80
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: dns-config
  namespace: lima-control
data:
  DNS_1: "CHANGE_ME"
  DNS_2: "CHANGE_ME"
  DNS_3: "CHANGE_ME"
  DNS_4: "CHANGE_ME"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: controller
  namespace: lima-control
spec:
  replicas: 1
  selector:
    matchLabels:
      app: controller
  template:
    metadata:
      labels:
        app: controller
    spec:
      containers:
      - name: controller
        image: busybox:1
        command: ["sh", "-c", "sleep 1d"]
        envFrom:
        - configMapRef:
            name: dns-config
EOF

kubectl -n lima-workload wait --for=condition=Ready pod/section100 --timeout=180s >/dev/null 2>&1 || true
kubectl -n lima-control rollout status deployment/controller --timeout=180s >/dev/null 2>&1 || true
