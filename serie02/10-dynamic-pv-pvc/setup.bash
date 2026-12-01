#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/10
cat >/opt/course/10/backup.yaml <<'EOF'
apiVersion: batch/v1
kind: Job
metadata:
  name: backup
spec:
  template:
    spec:
      containers:
      - name: backup
        image: busybox:1
        command: ["sh", "-c", "echo backup > /backup/result"]
        volumeMounts:
        - name: backup
          mountPath: /backup
      volumes:
      - name: backup
        emptyDir: {}
      restartPolicy: Never
EOF

# Ensure the rancher.io/local-path provisioner is available. The candidate
# still has to create the StorageClass local-backup.
if ! kubectl get pods -A -o name 2>/dev/null | grep -q 'local-path'; then
  kubectl apply -f https://raw.githubusercontent.com/rancher/local-path-provisioner/v0.0.30/deploy/local-path-storage.yaml >/dev/null 2>&1 || true
  kubectl -n local-path-storage rollout status deployment/local-path-provisioner --timeout=180s >/dev/null 2>&1 || true
fi
