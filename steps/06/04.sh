#!/bin/bash
source scripts/common.sh
lab_engine
cpu=qemu64
[[ $ENGINE != kvm ]] || cpu=host-passthrough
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

echo '--- Vérification ---'
v list --all
v dumpxml vl-pc | head -n 1
