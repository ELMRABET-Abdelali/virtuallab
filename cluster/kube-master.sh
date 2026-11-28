#!/bin/bash
set -Eeuo pipefail
ipaddr=${1:?}
[[ ! -e /etc/kubernetes/admin.conf ]] || { echo 'Existing control plane; refusing reinitialization'; exit 1; }
kubeadm init --node-name vl-master --apiserver-advertise-address "$ipaddr" --control-plane-endpoint "$ipaddr:6443" --pod-network-cidr 10.244.0.0/16 --cri-socket unix:///run/containerd/containerd.sock --skip-token-print
install -d -m 700 /root/.kube
install -m 600 /etc/kubernetes/admin.conf /root/.kube/config
export KUBECONFIG=/etc/kubernetes/admin.conf
curl -fsSL --retry 2 https://github.com/flannel-io/flannel/releases/download/v0.28.6/kube-flannel.yml -o /tmp/vl-flannel.yml
kubectl apply -f /tmp/vl-flannel.yml
# Force the VXLAN transport onto the private node IP, not the public NIC.
kubectl -n kube-flannel patch daemonset kube-flannel-ds --type strategic -p '{"spec":{"template":{"spec":{"containers":[{"name":"kube-flannel","args":["--ip-masq","--kube-subnet-mgr","--iface=$(NODE_IP)"],"env":[{"name":"NODE_IP","valueFrom":{"fieldRef":{"fieldPath":"status.hostIP"}}}]}]}}}}'
kubectl get nodes -o wide
