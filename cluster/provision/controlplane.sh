#!/usr/bin/env bash
set -euo pipefail

private_key=/tmp/killer-shell-lab-key
public_key=/tmp/killer-shell-lab-key.pub
if [[ ! -s "$private_key" || ! -s "$public_key" ]]; then
  echo "Lab SSH key missing. Start the VMs with ./cluster/up.sh." >&2
  exit 1
fi

install -d -m 700 /root/.ssh /home/vagrant/.ssh
install -m 600 "$private_key" /root/.ssh/killer-shell-lab
install -m 600 "$private_key" /home/vagrant/.ssh/killer-shell-lab
public_key_contents="$(cat "$public_key")"
if ! grep -qxF "$public_key_contents" /root/.ssh/authorized_keys 2>/dev/null; then
  printf '%s\n' "$public_key_contents" >>/root/.ssh/authorized_keys
fi
chmod 600 /root/.ssh/authorized_keys
cat >/home/vagrant/.ssh/config <<'EOF'
Host node01
  HostName 172.30.1.3
  User root
  IdentityFile /home/vagrant/.ssh/killer-shell-lab
  IdentitiesOnly yes
  StrictHostKeyChecking no
  UserKnownHostsFile /dev/null
Host node02
  HostName 172.30.1.4
  User root
  IdentityFile /home/vagrant/.ssh/killer-shell-lab
  IdentitiesOnly yes
  StrictHostKeyChecking no
  UserKnownHostsFile /dev/null
EOF
chown -R vagrant:vagrant /home/vagrant/.ssh
chmod 700 /home/vagrant/.ssh
chmod 600 /home/vagrant/.ssh/config
rm -f "$private_key" "$public_key"

cat >/etc/ssh/sshd_config.d/60-killer-shell-lab.conf <<'EOF'
PermitRootLogin prohibit-password
EOF
install -d -m 0755 /run/sshd
sshd -t
systemctl reload ssh

if [[ ! -s /etc/kubernetes/admin.conf ]]; then
  kubeadm init \
    --apiserver-advertise-address=172.30.1.2 \
    --apiserver-cert-extra-sans=controlplane \
    --pod-network-cidr=10.244.0.0/16 \
    --service-cidr=10.96.0.0/12 \
    --cri-socket=unix:///run/containerd/containerd.sock
fi

install -d -o vagrant -g vagrant /home/vagrant/.kube
install -m 600 -o vagrant -g vagrant /etc/kubernetes/admin.conf \
  /home/vagrant/.kube/config

calico_manifest=/tmp/killer-shell-calico.yaml
curl -fsSL \
  https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/calico.yaml \
  -o "$calico_manifest"
sed -i 's#192\.168\.0\.0/16#10.244.0.0/16#g' "$calico_manifest"
runuser -u vagrant -- kubectl apply -f "$calico_manifest"
runuser -u vagrant -- kubectl -n kube-system set env daemonset/calico-node \
  IP_AUTODETECTION_METHOD=kubernetes-internal-ip
rm -f "$calico_manifest"

for attempt in $(seq 1 90); do
  if runuser -u vagrant -- kubectl get nodes >/dev/null 2>&1; then
    break
  fi
  if [[ "$attempt" -eq 90 ]]; then
    echo "The Kubernetes API did not become ready." >&2
    exit 1
  fi
  sleep 2
done

controlplane_taint="$(
  runuser -u vagrant -- kubectl get node controlplane \
    -o jsonpath='{.spec.taints[?(@.key=="node-role.kubernetes.io/control-plane")].key}'
)"
if [[ -n "$controlplane_taint" ]]; then
  runuser -u vagrant -- kubectl taint node controlplane \
    node-role.kubernetes.io/control-plane-
fi
runuser -u vagrant -- kubectl wait --for=condition=Ready node/controlplane \
  --timeout=240s
