#!/bin/bash
source scripts/common.sh
if ! v domblklist vl-pc --inactive | grep -Fq "$I/practice.qcow2"; then
 if v domblklist vl-pc --inactive | grep -Eq '^vdb[[:space:]]'; then die "vdb occupé"; fi
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --persistent
fi
if ! v domblklist vl-pc | grep -Fq "$I/practice.qcow2"; then
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --live
fi

echo '--- Vérification ---'
v domblklist vl-pc
pc 'lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,SERIAL'
