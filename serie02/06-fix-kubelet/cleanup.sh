#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/06-fix-kubelet"
ssh -o StrictHostKeyChecking=no node01 'rm -f /etc/systemd/system/kubelet.service.d/99-broken.conf; systemctl daemon-reload; systemctl restart kubelet' >/dev/null 2>&1 || true
