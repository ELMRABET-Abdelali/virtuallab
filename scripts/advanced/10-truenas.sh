#!/bin/bash
source "$(dirname "$0")/../common.sh"
kvm
v net-info vl-net >/dev/null || die "Faire TP06"
v dominfo vl-server >/dev/null 2>&1 && exit 0
ISO="$(printenv TRUENAS_ISO || true)"
IMAGE="$(printenv TRUENAS_IMAGE || true)"
if [[ -z $ISO && -z $IMAGE ]]; then echo "EN ATTENTE TP 10: fournir TRUENAS_ISO ou TRUENAS_IMAGE (voir guide)"; exit 0; fi
args=()
if [[ -n $IMAGE ]]; then
 [[ -f $IMAGE ]] || die "Image absente"
 [[ -f "$I/server.qcow2" ]] || qemu-img convert -O qcow2 "$IMAGE" "$I/server.qcow2"
 args=(--import --print-xml)
else
 [[ -f $ISO ]] || die "ISO absente"
 install -m 644 "$ISO" "$I/server.iso"
 [[ -f "$I/server.qcow2" ]] || qemu-img create -f qcow2 "$I/server.qcow2" 24G
 args=(--cdrom "$I/server.iso" --print-xml 1)
fi
for x in nas1 nas2; do [[ -f "$I/$x.qcow2" ]] || qemu-img create -f qcow2 "$I/$x.qcow2" 10G; done
virt-install --connect qemu:///system --name vl-server --memory 8192 --vcpus 2  --os-variant generic \
 --disk path="$I/server.qcow2",format=qcow2,bus=sata --disk path="$I/nas1.qcow2",format=qcow2,bus=sata,serial=VLNAS1 --disk path="$I/nas2.qcow2",format=qcow2,bus=sata,serial=VLNAS2 \
 --network network=vl-net,model=e1000,mac=52:54:00:77:00:10 \
 --graphics vnc,listen=127.0.0.1,port=5910 "${args[@]}" --noautoconsole > "$D/server.xml"
v define "$D/server.xml"
echo "VM définie, OS et services à installer/vérifier. Voir guide."
