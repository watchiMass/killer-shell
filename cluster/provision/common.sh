#!/usr/bin/env bash
set -euo pipefail

node_name="${1:?node name is required}"
node_ip="${2:?node IP is required}"

export DEBIAN_FRONTEND=noninteractive

usermod --shell /bin/bash vagrant
usermod --shell /bin/bash root

swapoff -a
sed -i '/[[:space:]]swap[[:space:]]/ s/^/# disabled for Kubernetes lab: /' /etc/fstab

cat >/etc/modules-load.d/k8s.conf <<'EOF'
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

cat >/etc/sysctl.d/99-kubernetes-cri.conf <<'EOF'
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF
sysctl --system >/dev/null

apt-get update
apt-get install -y ca-certificates conntrack containerd curl ebtables gpg \
  openssh-server rsync socat

mkdir -p /etc/containerd
containerd config default >/etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
systemctl enable --now containerd
systemctl restart containerd

mkdir -p /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/v1.31/deb/Release.key" |
  gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /' \
  >/etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y cri-tools kubeadm kubectl kubelet

helm_version="v3.16.4"
helm_archive="/tmp/helm-${helm_version}-linux-amd64.tar.gz"
curl -fsSL "https://get.helm.sh/helm-${helm_version}-linux-amd64.tar.gz" \
  -o "$helm_archive"
helm_checksum="$(
  curl -fsSL "https://get.helm.sh/helm-${helm_version}-linux-amd64.tar.gz.sha256sum" |
    awk '{print $1}'
)"
if [[ ! "$helm_checksum" =~ ^[[:xdigit:]]{64}$ ]]; then
  echo "Could not read the Helm archive checksum." >&2
  exit 1
fi
printf '%s  %s\n' "$helm_checksum" "$helm_archive" | sha256sum --check -
tar -xzf "$helm_archive" -C /usr/local/bin --strip-components=1 linux-amd64/helm
rm -f "$helm_archive"

cat >/etc/default/kubelet <<EOF
KUBELET_EXTRA_ARGS=--node-ip=${node_ip}
EOF
systemctl enable kubelet

cat >/etc/hosts.tmp <<EOF
127.0.1.1 ${node_name}
172.30.1.2 controlplane r500.gateway
172.30.1.3 node01
172.30.1.4 node02
EOF
grep -vE '(^|[[:space:]])(controlplane|node01|node02|r500\.gateway)([[:space:]]|$)' /etc/hosts \
  >/etc/hosts.killer-shell
cat /etc/hosts.tmp >>/etc/hosts.killer-shell
cat /etc/hosts.killer-shell >/etc/hosts
rm -f /etc/hosts.tmp /etc/hosts.killer-shell

mkdir -p /opt/course /Volumes/Data
chown vagrant:vagrant /opt/course
chmod 775 /opt/course

etcd_version="v3.5.15"
etcd_archive="/tmp/etcd-${etcd_version}-linux-amd64.tar.gz"
curl -fsSL "https://github.com/etcd-io/etcd/releases/download/${etcd_version}/etcd-${etcd_version}-linux-amd64.tar.gz" \
  -o "$etcd_archive"
tar -xzf "$etcd_archive" -C /usr/local/bin --strip-components=1 \
  "etcd-${etcd_version}-linux-amd64/etcd" \
  "etcd-${etcd_version}-linux-amd64/etcdctl"
rm -f "$etcd_archive"
