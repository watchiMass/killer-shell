#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/15
kubectl create namespace project-snake --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat >/tmp/nginx-multi.conf <<'EOF'
server {
    listen 80;
    listen 1111;
    listen 2222;
    listen 3333;
    location / {
        return 200 "ok\n";
    }
}
EOF

kubectl -n project-snake create configmap nginx-multi --from-file=default.conf=/tmp/nginx-multi.conf --dry-run=client -o yaml | kubectl apply -f - >/dev/null

make_pod() {
  local name="$1" app="$2"
  cat <<EOF | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: $name
  namespace: project-snake
  labels:
    app: $app
spec:
  containers:
  - name: nginx
    image: nginx:1-alpine
    ports:
    - containerPort: 80
    - containerPort: 1111
    - containerPort: 2222
    - containerPort: 3333
    volumeMounts:
    - name: conf
      mountPath: /etc/nginx/conf.d/default.conf
      subPath: default.conf
  volumes:
  - name: conf
    configMap:
      name: nginx-multi
EOF
}

make_pod backend-1 backend
make_pod backend-2 backend
make_pod db1-1 db1
make_pod db2-1 db2
make_pod vault-1 vault

kubectl -n project-snake wait --for=condition=Ready pod --all --timeout=180s >/dev/null 2>&1 || true
