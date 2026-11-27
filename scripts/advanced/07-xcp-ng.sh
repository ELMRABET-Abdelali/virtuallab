#!/bin/bash
source "$(dirname "$0")/../common.sh"
kvm
v net-info vl-net >/dev/null || die "Faire TP06"
v dominfo vl-xen >/dev/null 2>&1 && exit 0
ISO="$(printenv XCP_ISO || true)"
IMAGE="$(printenv XCP_IMAGE || true)"
if [[ -z $ISO && -z $IMAGE ]]; then echo "EN ATTENTE TP 07: fournir XCP_ISO ou XCP_IMAGE (voir guide)"; exit 0; fi
args=()
if [[ -n $IMAGE ]]; then
 [[ -f $IMAGE ]] || die "Image absente"
 [[ -f "$I/xen.qcow2" ]] || qemu-img convert -O qcow2 "$IMAGE" "$I/xen.qcow2"
 args=(--import --print-xml)
else
 [[ -f $ISO ]] || die "ISO absente"
 install -m 644 "$ISO" "$I/xen.iso"
 [[ -f "$I/xen.qcow2" ]] || qemu-img create -f qcow2 "$I/xen.qcow2" 70G
 args=(--cdrom "$I/xen.iso" --print-xml 1)
fi
grep -Eq '\b(vmx|svm)\b' /proc/cpuinfo || die 'Extensions CPU absentes'
virt-install --connect qemu:///system --name vl-xen --memory 8192 --vcpus 2 --cpu host-passthrough --os-variant generic \
 --disk path="$I/xen.qcow2",format=qcow2,bus=sata  \
 --network network=vl-net,model=e1000,mac=52:54:00:77:00:30 \
 --graphics vnc,listen=127.0.0.1,port=5911 "${args[@]}" --noautoconsole > "$D/xen.xml"
v define "$D/xen.xml"
echo "VM définie, OS et services à installer/vérifier. Voir guide."
