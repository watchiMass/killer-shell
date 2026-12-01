#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/13
kubectl create namespace project-r500 --dry-run=client -o yaml | kubectl apply -f - >/dev/null

# --- Backends -------------------------------------------------------------
cat >/opt/course/13/ingress.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: r500-ingress
  namespace: project-r500
spec:
  rules:
  - host: r500.gateway
    http:
      paths:
      - path: /desktop
        pathType: Prefix
        backend:
          service:
            name: desktop
            port:
              number: 80
      - path: /mobile
        pathType: Prefix
        backend:
          service:
            name: mobile
            port:
              number: 80
EOF

kubectl -n project-r500 create configmap desktop-index --from-literal=index.html=desktop --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl -n project-r500 create configmap mobile-index  --from-literal=index.html=mobile  --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat <<'EOF' | kubectl apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  name: desktop
  namespace: project-r500
spec:
  replicas: 1
  selector:
    matchLabels: {app: desktop}
  template:
    metadata:
      labels: {app: desktop}
    spec:
      containers:
      - name: nginx
        image: nginx:1-alpine
        ports: [{containerPort: 80}]
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap: {name: desktop-index}
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: mobile
  namespace: project-r500
spec:
  replicas: 1
  selector:
    matchLabels: {app: mobile}
  template:
    metadata:
      labels: {app: mobile}
    spec:
      containers:
      - name: nginx
        image: nginx:1-alpine
        ports: [{containerPort: 80}]
        volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
      volumes:
      - name: html
        configMap: {name: mobile-index}
---
apiVersion: v1
kind: Service
metadata:
  name: desktop
  namespace: project-r500
spec:
  selector: {app: desktop}
  ports:
  - port: 80
    targetPort: 80
---
apiVersion: v1
kind: Service
metadata:
  name: mobile
  namespace: project-r500
spec:
  selector: {app: mobile}
  ports:
  - port: 80
    targetPort: 80
EOF

kubectl -n project-r500 rollout status deployment/desktop --timeout=180s >/dev/null 2>&1 || true
kubectl -n project-r500 rollout status deployment/mobile  --timeout=180s >/dev/null 2>&1 || true

# --- Gateway API CRDs + Traefik ------------------------------------------
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.2.1/standard-install.yaml >/dev/null 2>&1 || true

if command -v helm >/dev/null 2>&1; then
  helm repo add traefik https://traefik.github.io/charts >/dev/null 2>&1 || true
  helm repo update >/dev/null 2>&1 || true
  helm upgrade --install traefik traefik/traefik -n traefik --create-namespace \
    --set providers.kubernetesGateway.enabled=true \
    --set providers.kubernetesIngress.enabled=false \
    >/dev/null 2>&1 || true
  kubectl -n traefik rollout status deployment/traefik --timeout=240s >/dev/null 2>&1 || true
else
  echo "WARNING: helm is not installed; Gateway API controller will be unavailable" >&2
fi

# A dedicated NodePort Service on 30080 -> Traefik web entrypoint (8000).
cat <<'EOF' | kubectl apply -f - >/dev/null 2>&1 || true
apiVersion: v1
kind: Service
metadata:
  name: traefik-gateway
  namespace: traefik
spec:
  type: NodePort
  selector:
    app.kubernetes.io/name: traefik
    app.kubernetes.io/instance: traefik
  ports:
  - name: web
    port: 80
    targetPort: 8000
    nodePort: 30080
    protocol: TCP
EOF

# --- Gateway --------------------------------------------------------------
cat <<'EOF' | kubectl apply -f - >/dev/null 2>&1 || true
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: r500-gateway
  namespace: project-r500
spec:
  gatewayClassName: traefik
  listeners:
  - name: web
    protocol: HTTP
    port: 8000
    hostname: r500.gateway
    allowedRoutes:
      namespaces:
        from: Same
EOF

# Make r500.gateway resolve to the controlplane on both hosts.
grep -q 'r500.gateway' /etc/hosts 2>/dev/null || echo '172.30.1.2 r500.gateway' >> /etc/hosts
ssh -o StrictHostKeyChecking=no node01 \
  "grep -q 'r500.gateway' /etc/hosts 2>/dev/null || echo '172.30.1.2 r500.gateway' >> /etc/hosts" \
  >/dev/null 2>&1 || true

# Wait for the controller to accept the Gateway.
for _ in $(seq 1 90); do
  accepted="$(kubectl -n project-r500 get gateway r500-gateway -o jsonpath='{.status.conditions[?(@.type=="Accepted")].status}' 2>/dev/null || true)"
  [ "$accepted" = "True" ] && break
  sleep 2
done
