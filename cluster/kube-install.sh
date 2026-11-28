#!/bin/bash
set -Eeuo pipefail
source /etc/os-release
[[ $EUID == 0 && $ID == ubuntu && $VERSION_ID == 24.04 ]]
ipaddr=${1:?private node IP required}
export DEBIAN_FRONTEND=noninteractive
if systemctl is-active --quiet docker; then echo "Stop Docker/Swarm first"; exit 1; fi
swapoff -a
# Disable swap persistently on these dedicated lab VMs.
cp -an /etc/fstab /etc/fstab.vl-before-k8s
sed -i -E '/^[[:space:]]*#/! { /[[:space:]]swap[[:space:]]/s/^/# vl-k8s /; }' /etc/fstab
printf 'overlay\nbr_netfilter\n' > /etc/modules-load.d/vl-k8s.conf
modprobe overlay
modprobe br_netfilter
cat > /etc/sysctl.d/99-vl-k8s.conf <<'EOF'
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF
sysctl --system >/dev/null
apt-get update
apt-get install -y ca-certificates curl gpg nfs-common
if ! command -v containerd >/dev/null; then apt-get install -y containerd; fi
install -d /etc/containerd /etc/apt/keyrings
[[ ! -f /etc/containerd/config.toml ]] || cp -an /etc/containerd/config.toml /etc/containerd/config.toml.vl-original
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/g' /etc/containerd/config.toml
grep -q 'SystemdCgroup = true' /etc/containerd/config.toml
systemctl enable --now containerd
systemctl restart containerd
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.35/deb/Release.key | gpg --batch --yes --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.35/deb/ /' > /etc/apt/sources.list.d/kubernetes.list
apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl
printf 'KUBELET_EXTRA_ARGS=--node-ip=%s\n' "$ipaddr" > /etc/default/kubelet
systemctl enable kubelet
kubeadm version
containerd --version
crictl --runtime-endpoint unix:///run/containerd/containerd.sock info >/dev/null
