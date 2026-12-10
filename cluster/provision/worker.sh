#!/usr/bin/env bash
set -euo pipefail

private_key=/tmp/killer-shell-lab-key
public_key=/tmp/killer-shell-lab-key.pub
if [[ ! -s "$private_key" || ! -s "$public_key" ]]; then
  echo "Lab SSH key missing. Start the VMs with ./cluster/up.sh." >&2
  exit 1
fi

install -d -m 700 /root/.ssh
install -m 600 "$private_key" /root/.ssh/killer-shell-lab
public_key_contents="$(cat "$public_key")"
if ! grep -qxF "$public_key_contents" /root/.ssh/authorized_keys 2>/dev/null; then
  printf '%s\n' "$public_key_contents" >>/root/.ssh/authorized_keys
fi
chmod 600 /root/.ssh/authorized_keys
rm -f "$private_key" "$public_key"

cat >/etc/ssh/sshd_config.d/60-killer-shell-lab.conf <<'EOF'
PermitRootLogin prohibit-password
EOF
install -d -m 0755 /run/sshd
sshd -t
systemctl reload ssh

join_error="$(mktemp)"
trap 'rm -f "$join_error"' EXIT
join_command=""
for attempt in $(seq 1 60); do
  if join_command="$(
    ssh -i /root/.ssh/killer-shell-lab \
      -o IdentitiesOnly=yes \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      root@172.30.1.2 kubeadm token create --print-join-command \
      2>"$join_error"
  )"; then
    break
  fi
  if [[ "$attempt" -eq 60 ]]; then
    cat "$join_error" >&2
    echo "Could not obtain a kubeadm join command after waiting 5 minutes." >&2
    exit 1
  fi
  sleep 5
done
rm -f "$join_error"
trap - EXIT
read -r _ _ api_endpoint _ token _ ca_hash <<<"$join_command"
if [[ -z "$api_endpoint" || -z "$token" || "$ca_hash" != sha256:* ]]; then
  echo "Could not obtain a valid kubeadm join command from controlplane." >&2
  exit 1
fi

if [[ ! -f /etc/kubernetes/kubelet.conf ]]; then
  kubeadm join "$api_endpoint" \
    --token "$token" \
    --discovery-token-ca-cert-hash "$ca_hash" \
    --cri-socket=unix:///run/containerd/containerd.sock
fi
