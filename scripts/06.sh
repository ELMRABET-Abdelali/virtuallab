#!/bin/bash
source "$(dirname "$0")/common.sh"
lab_engine
cpu=qemu64
[[ $ENGINE != kvm ]] || cpu=host-passthrough
[[ -f "$I/pc.qcow2" ]] || die "Faire TP05"
apt-get install -y libvirt-daemon-system libvirt-clients virtinst cockpit-machines virt-manager
systemctl enable --now libvirtd
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then
 pid=$(cat "$D/qemu.pid")
 ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo poweroff || true
 for i in $(seq 1 120); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
 ! kill -0 "$pid" 2>/dev/null || die "QEMU encore actif"
fi
if ! v net-info vl-net >/dev/null 2>&1; then
 ip route | grep -q '10\.77\.0\.0/24' && die "Réseau déjà utilisé"
 cat > "$D/net.xml" <<'EOF'
<network><name>vl-net</name><forward mode='nat'/><bridge name='vlbr0'/>
<ip address='10.77.0.1' netmask='255.255.255.0'><dhcp>
<range start='10.77.0.100' end='10.77.0.200'/>
<host mac='52:54:00:77:00:20' name='pc' ip='10.77.0.20'/>
<host mac='52:54:00:77:00:10' name='server' ip='10.77.0.10'/>
<host mac='52:54:00:77:00:30' name='xen' ip='10.77.0.30'/>
</dhcp></ip></network>
EOF
 v net-define "$D/net.xml"
fi
v net-info vl-net | grep -q 'Active:.*yes' || v net-start vl-net
v net-autostart vl-net
if ! v dominfo vl-pc >/dev/null 2>&1; then
 virt-install --connect qemu:///system --name vl-pc --virt-type "$ENGINE" --memory 1536 --vcpus 2 --cpu "$cpu" \
 --import --os-variant generic --disk path="$I/pc.qcow2",format=qcow2,bus=virtio \
 --disk path="$I/seed.iso",device=cdrom,bus=sata --network network=vl-net,model=virtio,mac=52:54:00:77:00:20 \
 --graphics vnc,listen=127.0.0.1,port=5905 --noautoconsole --wait 0
fi
v domstate vl-pc | grep -q running || v start vl-pc
v autostart vl-pc
waitpc
v list --all
