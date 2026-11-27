#!/bin/bash
source "$(dirname "$0")/common.sh"
v dominfo vl-pc >/dev/null || die "Faire TP06"
waitpc
[[ -f "$I/practice.qcow2" ]] || qemu-img create -f qcow2 "$I/practice.qcow2" 256M
if ! v domblklist vl-pc --inactive | grep -Fq "$I/practice.qcow2"; then
 if v domblklist vl-pc --inactive | grep -Eq '^vdb[[:space:]]'; then die "vdb occupé"; fi
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --persistent
fi
if ! v domblklist vl-pc | grep -Fq "$I/practice.qcow2"; then
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --live
fi
v dominfo vl-pc
v domblklist vl-pc
v domiflist vl-pc
pc 'lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,SERIAL'
echo "Disque ajouté. XE/Xen = comparaison théorique, non exécutée."
