#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/5/api-gateway/{base,staging,prod}

kubectl create namespace api-gateway-staging --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl create namespace api-gateway-prod --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat >/opt/course/5/api-gateway/base/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-gateway
  labels:
    app: api-gateway
spec:
  replicas: 1
  selector:
    matchLabels:
      app: api-gateway
  template:
    metadata:
      labels:
        app: api-gateway
    spec:
      containers:
      - name: nginx
        image: nginx:1-alpine
        ports:
        - containerPort: 80
        resources:
          requests:
            cpu: 100m
            memory: 64Mi
EOF

cat >/opt/course/5/api-gateway/base/configmap.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: horizontal-scaling-config
data:
  external-autoscaler: "true"
EOF

cat >/opt/course/5/api-gateway/base/kustomization.yaml <<'EOF'
resources:
- deployment.yaml
- configmap.yaml
EOF

cat >/opt/course/5/api-gateway/staging/kustomization.yaml <<'EOF'
resources:
- ../base
namespace: api-gateway-staging
EOF

cat >/opt/course/5/api-gateway/prod/kustomization.yaml <<'EOF'
resources:
- ../base
namespace: api-gateway-prod
EOF

kubectl kustomize /opt/course/5/api-gateway/staging | kubectl apply -f - >/dev/null
kubectl kustomize /opt/course/5/api-gateway/prod    | kubectl apply -f - >/dev/null

kubectl -n api-gateway-staging rollout status deployment/api-gateway --timeout=180s >/dev/null 2>&1 || true
kubectl -n api-gateway-prod    rollout status deployment/api-gateway --timeout=180s >/dev/null 2>&1 || true
