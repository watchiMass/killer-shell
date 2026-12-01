#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/6

# Break the kubelet on the worker with an invalid systemd drop-in. The base
# unit's ExecStart is overridden by the empty assignment, so the candidate can
# simply remove or fix this drop-in.
ssh -o StrictHostKeyChecking=no node01 'bash -s' <<'EOF' >/dev/null 2>&1 || true
set -e
mkdir -p /etc/systemd/system/kubelet.service.d
cat >/etc/systemd/system/kubelet.service.d/99-broken.conf <<'CONF'
[Service]
ExecStart=
ExecStart=/usr/bin/kubelet --this-flag-does-not-exist
CONF
systemctl daemon-reload
systemctl restart kubelet || true
EOF

# Wait until the node is reported NotReady (or give up after a while).
for _ in $(seq 1 60); do
  ready="$(kubectl get node node01 -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
  [ "$ready" = "False" ] && break
  sleep 2
done
