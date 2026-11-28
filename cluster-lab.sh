#!/bin/bash
# Run only on the dedicated future control-plane. No credentials in Git.
set -Eeuo pipefail
cd "$(dirname "$0")"
[[ $EUID == 0 && $# == 4 ]] || { echo 'Usage: bash cluster-lab.sh docker|swarm|k8s MASTER_PRIVATE_IP WORKER1_PRIVATE_IP WORKER2_PRIVATE_IP'; exit 2; }
phase=$1; master=$2; w1=$3; w2=$4
[[ $phase == docker || $phase == swarm || $phase == k8s ]] || exit 2
python3 - "$master" "$w1" "$w2" <<'PY'
import ipaddress,sys
ips=[ipaddress.IPv4Address(x) for x in sys.argv[1:]]
nets=[ipaddress.ip_network(x) for x in ['10.0.0.0/8','172.16.0.0/12','192.168.0.0/16']]
reserved=[ipaddress.ip_network(x) for x in ['10.244.0.0/16','10.96.0.0/12','172.17.0.0/16','172.18.0.0/16','10.0.0.0/24','10.0.1.0/24']]
assert len(set(ips))==3 and all(any(i in n for n in nets) and not any(i in n for n in reserved) for i in ips), 'Use 3 distinct RFC1918 addresses outside lab network ranges (recommended 192.168.50.0/24)'
PY
ip -4 -o addr show | awk '{print $4}' | cut -d/ -f1 | grep -Fx "$master" >/dev/null || { echo "MASTER_PRIVATE_IP not assigned locally"; exit 1; }
echo 'Use only dedicated Ubuntu 24.04 VMs. Configure cloud firewall BEFORE this script.'
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]]
install -d -m 700 /root/.ssh
key=${VL_SSH_KEY:-/root/.ssh/vl-cluster}
[[ -f "$key" ]] || ssh-keygen -q -t ed25519 -N '' -f "$key"
opts=(-i "$key" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=8)
remote(){ local ip=$1; shift; ssh "${opts[@]}" -o BatchMode=yes "root@$ip" "$@"; }
for ip in "$w1" "$w2"; do
 if ! remote "$ip" true; then
  echo "Authorize dedicated lab SSH key on $ip (root password if enabled, or install public key through console)."
  ssh-copy-id -i "$key.pub" -o StrictHostKeyChecking=accept-new "root@$ip"
 fi
 remote "$ip" "test \"\$(. /etc/os-release; echo \"\$ID \$VERSION_ID\")\" = 'ubuntu 24.04' && ip -4 -o addr show | awk '{print \$4}' | cut -d/ -f1 | grep -Fx '$ip'"
 remote "$ip" 'install -d -m 700 /root/vl-cluster'
 scp -q "${opts[@]}" -r cluster "root@$ip:/root/vl-cluster/"
done
r(){ local ip=$1; shift; remote "$ip" "cd /root/vl-cluster/cluster && $*"; }
hostnamectl set-hostname vl-master
remote "$w1" 'hostnamectl set-hostname vl-worker1'
remote "$w2" 'hostnamectl set-hostname vl-worker2'
if [[ $phase == docker || $phase == swarm ]]; then
 if [[ $phase == docker ]]; then
 echo '=== Docker / Portainer / manual containers / Compose on worker1 ==='
 r "$w1" 'bash standalone.sh'
 else
 r "$w1" 'bash docker-install.sh'
 fi
 echo '=== Docker on worker2 ==='
 r "$w2" 'bash docker-install.sh'
 echo '=== Swarm private network ==='
 r "$w1" "bash swarm-manager.sh $w1 $w2"
 token=$(remote "$w1" 'docker swarm join-token -q worker')
 remote "$w2" "docker swarm join --token '$token' --advertise-addr '$w2' --listen-addr '$w2:2377' --data-path-addr '$w2' '$w1:2377' >/dev/null"
 remote "$w2" 'install -d -m 700 /root/vl-cluster-secrets; docker info --format "{{.Swarm.NodeID}}" > /root/vl-cluster-secrets/swarm-node'
 unset token
 remote "$w1" 'docker node ls'
 r "$w1" "bash swarm-deploy.sh $w1"
 echo 'Swarm ready. Browse worker1 PUBLIC IP on port 80. Portainer on 9443 (admin source only).'
 echo "Portainer password (if installed): ssh -i $key root@$w1 'cat /root/vl-cluster-secrets/portainer' (from master)"
else
 echo '=== Switch dedicated lab workers from Swarm to Kubernetes ==='
 # Only leave a swarm created by this lab. No global prune or deletion of volumes.
 for ip in "$w1" "$w2"; do
  remote "$ip" 'if systemctl is-active --quiet docker; then state=$(docker info --format "{{.Swarm.LocalNodeState}}"); if [ "$state" = active ]; then test -s /root/vl-cluster-secrets/swarm-node && test "$(cat /root/vl-cluster-secrets/swarm-node)" = "$(docker info --format "{{.Swarm.NodeID}}")" || { echo "Unrecognized swarm"; exit 1; }; fi; fi'
 done
 remote "$w1" 'if systemctl is-active --quiet docker; then if [ "$(docker info --format "{{.Swarm.ControlAvailable}}")" = true ]; then test -z "$(docker stack ls --format "{{.Name}}" | grep -vx vlwp)" || { echo "Other stacks exist"; exit 1; }; test -z "$(docker service ls --format "{{.Name}}" | grep -v "^vlwp_")" || { echo "Other services exist"; exit 1; }; if docker stack ls --format "{{.Name}}" | grep -qx vlwp; then docker stack rm vlwp; fi; for i in $(seq 1 30); do [ -z "$(docker service ls -q)" ] && break; sleep 2; done; test -z "$(docker service ls -q)"; fi; fi'
 remote "$w2" 'if systemctl is-active --quiet docker && [ "$(docker info --format "{{.Swarm.LocalNodeState}}")" = active ]; then docker swarm leave; fi'
 remote "$w1" 'if systemctl is-active --quiet docker && [ "$(docker info --format "{{.Swarm.LocalNodeState}}")" = active ]; then docker swarm leave --force; fi'
 for ip in "$w1" "$w2"; do
  remote "$ip" 'if systemctl is-active --quiet docker; then if docker ps -a --format "{{.Names}}" | grep -qx vl-portainer; then docker stop vl-portainer >/dev/null; fi; test -z "$(docker ps -q)" || { docker ps; echo "Other containers still running; stop manually"; exit 1; }; systemctl disable --now docker.socket docker.service; fi'
 done
 remote "$w1" 'if [ -L /etc/nginx/sites-enabled/vl-cluster ]; then rm /etc/nginx/sites-enabled/vl-cluster; systemctl stop nginx; systemctl disable nginx; fi; if [ -f /etc/exports.d/vl-swarm-wp.exports ]; then mv /etc/exports.d/vl-swarm-wp.exports /etc/exports.d/vl-swarm-wp.exports.disabled; exportfs -ra; fi; install -d -m 755 /srv/vl-cluster/k8s-db'
 [[ ! -e /etc/kubernetes/admin.conf ]] || { echo "Existing master; do not reset automatically"; exit 1; }
 echo '=== Install Kubernetes and containerd on 3 nodes in parallel ==='
 r "$w1" "bash kube-install.sh $w1" & a=$!
 r "$w2" "bash kube-install.sh $w2" & b=$!
 bash cluster/kube-install.sh "$master" & c=$!
 rc=0; wait "$a" || rc=1; wait "$b" || rc=1; wait "$c" || rc=1; [[ $rc == 0 ]]
 bash cluster/kube-master.sh "$master"
 join=$(kubeadm token create --ttl 30m --print-join-command)
 echo '=== Join the two workers (private API) ==='
 remote "$w1" "$join --node-name vl-worker1 --cri-socket unix:///run/containerd/containerd.sock" & a=$!
 remote "$w2" "$join --node-name vl-worker2 --cri-socket unix:///run/containerd/containerd.sock" & b=$!
 rc=0; wait "$a" || rc=1; wait "$b" || rc=1; [[ $rc == 0 ]]
 unset join
 bash cluster/kube-deploy.sh "$master" "$w1" "$w2"
 echo 'Kubernetes ready. Browse MASTER PUBLIC IP on port 80. Swarm data retained, not migrated.'
fi
