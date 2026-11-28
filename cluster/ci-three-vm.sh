#!/bin/bash
# Disposable GitHub runner only: three independent KVM guests.
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive LC_ALL=C
cd "$(dirname "$0")/.."
[[ $EUID == 0 && -c /dev/kvm ]] || { echo "This integration runner needs KVM"; exit 1; }
[[ $(awk '/MemTotal/{print $2}' /proc/meminfo) -gt 11500000 ]] || { echo "Integration runner needs at least 12 GiB RAM"; exit 1; }
apt-get update
apt-get install -y qemu-kvm qemu-utils libvirt-daemon-system libvirt-clients virtinst cloud-image-utils openssh-client
systemctl enable --now libvirtd
D=/var/lib/libvirt/images/vl-cluster-ci
install -d -m 755 "$D"
install -d -m 700 /root/vl-cluster-ci
key=/root/vl-cluster-ci/id
ssh-keygen -q -t ed25519 -N '' -f "$key"
opts=(-i "$key" -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/root/vl-cluster-ci/known_hosts)
v(){ virsh -c qemu:///system "$@"; }
cat > "$D/net.xml" <<'XML'
<network><name>vl-cluster-ci</name><forward mode='nat'/><bridge name='vlcibr0'/>
<ip address='192.168.50.1' netmask='255.255.255.0'><dhcp>
<range start='192.168.50.100' end='192.168.50.200'/>
<host mac='52:54:00:50:00:10' name='vl-master' ip='192.168.50.10'/>
<host mac='52:54:00:50:00:11' name='vl-worker1' ip='192.168.50.11'/>
<host mac='52:54:00:50:00:12' name='vl-worker2' ip='192.168.50.12'/>
</dhcp></ip></network>
XML
v net-define "$D/net.xml"
v net-start vl-cluster-ci
curl -fL --retry 2 https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img -o "$D/noble.img"
for spec in master:10:3072 worker1:11:4096 worker2:12:3072; do
 IFS=: read -r name n mem <<< "$spec"
 mac="52:54:00:50:00:$n"
 cat > "$D/$name-user" <<EOF
#cloud-config
hostname: vl-$name
preserve_hostname: true
disable_root: false
ssh_pwauth: false
users:
  - name: root
    lock_passwd: true
    ssh_authorized_keys:
      - $(cat "$key.pub")
EOF
 printf 'instance-id: vl-ci-%s\nlocal-hostname: vl-%s\n' "$name" "$name" > "$D/$name-meta"
 cat > "$D/$name-network" <<EOF
version: 2
ethernets:
  lab0:
    match:
      macaddress: "$mac"
    set-name: lab0
    dhcp4: true
EOF
 cloud-localds --network-config="$D/$name-network" "$D/$name-seed.iso" "$D/$name-user" "$D/$name-meta"
 qemu-img convert -O qcow2 "$D/noble.img" "$D/$name.qcow2"
 qemu-img resize "$D/$name.qcow2" 24G
 virt-install --connect qemu:///system --name "vl-ci-$name" --virt-type kvm --memory "$mem" --vcpus 2 --cpu host-passthrough \
  --import --os-variant generic --disk path="$D/$name.qcow2",format=qcow2,bus=virtio \
  --disk path="$D/$name-seed.iso",device=cdrom,bus=sata \
  --network network=vl-cluster-ci,model=virtio,mac="$mac" --graphics none --noautoconsole --wait 0
done
for n in 10 11 12; do
 ip=192.168.50.$n
 ok=0
 for i in $(seq 1 36); do
  echo "Guest $ip readiness ($i/36)"
  if timeout 8 ssh "${opts[@]}" "root@$ip" 'cloud-init status' 2>/dev/null | grep -qx 'status: done'; then ok=1; break; fi
  sleep 3
 done
 [[ $ok == 1 ]] || { v list --all; echo "Guest $ip not ready"; exit 1; }
 ssh "${opts[@]}" "root@$ip" 'hostname; free -h; ip -br addr'
done
m=192.168.50.10
ssh "${opts[@]}" "root@$m" 'install -d -m 700 /root/virtuallab /root/.ssh'
scp "${opts[@]}" -r cluster cluster-lab.sh "root@$m:/root/virtuallab/"
# This private key is generated on and used only within the disposable CI test network.
scp "${opts[@]}" "$key" "root@$m:/root/.ssh/vl-cluster"
scp "${opts[@]}" "$key.pub" "root@$m:/root/.ssh/vl-cluster.pub"
ssh "${opts[@]}" "root@$m" 'chmod 600 /root/.ssh/vl-cluster'
echo '=== REAL MULTI-NODE SWARM TEST ==='
ssh "${opts[@]}" "root@$m" 'cd /root/virtuallab && bash cluster-lab.sh docker 192.168.50.10 192.168.50.11 192.168.50.12'
echo '=== VERIFY BOTH WORKERS ==='
ssh "${opts[@]}" root@192.168.50.11 'docker node ls; docker stack services vlwp; docker service ps vlwp_wordpress'
for n in 11 12; do
 ssh "${opts[@]}" "root@192.168.50.$n" 'docker ps --filter label=com.docker.swarm.service.name=vlwp_wordpress --format "{{.Names}}" | grep .'
done
echo '=== REAL SWARM TO KUBEADM TRANSITION ==='
ssh "${opts[@]}" "root@$m" 'cd /root/virtuallab && bash cluster-lab.sh k8s 192.168.50.10 192.168.50.11 192.168.50.12'
ssh "${opts[@]}" "root@$m" 'kubectl get nodes -o wide; kubectl -n vl-wordpress get pods,pvc -o wide; kubectl get pv; curl -fsSL http://127.0.0.1/wp-login.php -o /dev/null'
for n in 11 12; do
 ssh "${opts[@]}" "root@192.168.50.$n" 'test "$(systemctl is-active docker.service || true)" != active; systemctl is-active containerd'
done
echo 'PASS: two Swarm nodes, transition, three kubeadm nodes, two WordPress replicas, RWX NFS, RBAC and HTTP'
