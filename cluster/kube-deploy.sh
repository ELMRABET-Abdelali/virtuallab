#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
master=${1:?}; w1=${2:?}; w2=${3:?}
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl wait --for=condition=Ready node/vl-master node/vl-worker1 node/vl-worker2 --timeout=240s
kubectl get nodes -o wide
bash nfs.sh /srv/vl-cluster/k8s-wp "$master" "$w1" "$w2"
# Pinned upstream NFS CSI manifests include the controller/node RBAC.
curl -fsSL https://raw.githubusercontent.com/kubernetes-csi/csi-driver-nfs/v4.12.1/deploy/install-driver.sh -o /tmp/vl-nfs-csi.sh
bash /tmp/vl-nfs-csi.sh v4.12.1
kubectl -n kube-system rollout status deployment/csi-nfs-controller --timeout=180s
kubectl -n kube-system rollout status daemonset/csi-nfs-node --timeout=180s
kubectl create namespace vl-wordpress --dry-run=client -o yaml | kubectl apply -f -
umask 077
install -d -m 700 /root/vl-cluster-secrets
for file in k8s-db k8s-root; do
 [[ -s /root/vl-cluster-secrets/$file ]] || openssl rand -hex 20 > "/root/vl-cluster-secrets/$file"
done
# Remove trailing newline in file-based secrets.
kubectl -n vl-wordpress get secret db-credentials >/dev/null 2>&1 || kubectl -n vl-wordpress create secret generic db-credentials --from-literal=password="$(cat /root/vl-cluster-secrets/k8s-db)" --from-literal=root="$(cat /root/vl-cluster-secrets/k8s-root)"
sed "s/__MASTER__/$master/g" k8s-wordpress.yml > /root/vl-k8s-wordpress.yml
kubectl apply -f /root/vl-k8s-wordpress.yml
kubectl -n vl-wordpress rollout status deployment/db --timeout=240s
kubectl -n vl-wordpress rollout status deployment/wordpress --timeout=240s
kubectl -n vl-wordpress scale deployment/wordpress --replicas=2
kubectl -n vl-wordpress rollout status deployment/wordpress --timeout=240s
kubectl -n vl-wordpress get pods -o wide
kubectl -n vl-wordpress get pvc
mapfile -t pods < <(kubectl -n vl-wordpress get pods -l app=wordpress -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}')
[[ ${#pods[@]} == 2 ]]
kubectl -n vl-wordpress exec "${pods[0]}" -- sh -c 'echo "VirtualLab RWX proof" > /var/www/html/vl-proof.txt'
kubectl -n vl-wordpress exec "${pods[1]}" -- grep -Fx 'VirtualLab RWX proof' /var/www/html/vl-proof.txt
kubectl -n vl-wordpress exec "${pods[0]}" -- rm /var/www/html/vl-proof.txt
kubectl get pv
kubectl auth can-i list pods --as=system:serviceaccount:vl-wordpress:observer -n vl-wordpress
if kubectl auth can-i get secrets --as=system:serviceaccount:vl-wordpress:observer -n vl-wordpress; then echo 'Unexpected secret access'; exit 1; fi
bash proxy.sh k8s "$w1" "$w2"
for ip in "$w1" "$w2"; do curl -fsSL --max-time 15 "http://$ip:30080/wp-login.php" -o /dev/null; done
curl -fsSL --max-time 15 http://127.0.0.1/wp-login.php -o /tmp/vl-k8s-http.html
grep -qi wordpress /tmp/vl-k8s-http.html
echo 'PASS Kubernetes: nodes Ready, DB + 2 WordPress, persistent storage, RBAC and HTTP'
