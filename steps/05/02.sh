#!/bin/bash
source scripts/common.sh
if [[ ! -s "$D/noble.img" ]]; then
 curl -fL --retry 3 -o "$D/noble.tmp" https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
 mv "$D/noble.tmp" "$D/noble.img"
fi
if [[ ! -f "$I/pc.qcow2" ]]; then
 qemu-img convert -O qcow2 "$D/noble.img" "$I/pc.qcow2"
 qemu-img resize "$I/pc.qcow2" 12G
fi

echo '--- Vérification ---'
qemu-img info --force-share "$I/pc.qcow2"
