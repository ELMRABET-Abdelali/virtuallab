#!/bin/bash
set -Eeuo pipefail
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
D=/var/lib/virtuallab
I=/var/lib/libvirt/images/virtuallab
M=/mnt/virtuallab-raid
[[ $EUID == 0 ]] || { echo 'Utiliser sudo'; exit 1; }
install -d -m 700 "$D"
install -d -m 755 "$I"
die(){ echo "ERREUR: $*" >&2; exit 1; }
v(){ virsh -c qemu:///system "$@"; }
pc(){ ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=5 lab@10.77.0.20 "$@"; }
waitpc(){ for i in $(seq 1 150); do if pc true 2>/dev/null; then pc sudo cloud-init status --wait; return; fi; sleep 3; done; die "PC inaccessible"; }
kvm(){ [[ $(uname -m) == x86_64 && -c /dev/kvm ]] || die "KVM absent"; }
loop(){ local l; l=$(losetup -j "$1" | cut -d: -f1 | head -1); [[ -n $l ]] || l=$(losetup -fP --show "$1"); echo "$l"; }

lab_engine(){
 [[ $(uname -m) == x86_64 ]] || die "Hôte x86-64 requis"
 if [[ -s "$D/engine" ]]; then
  ENGINE=$(cat "$D/engine")
 else
  ENGINE=qemu
  if [[ -c /dev/kvm ]] && (exec 9<>/dev/kvm) 2>/dev/null; then ENGINE=kvm; fi
  printf '%s\n' "$ENGINE" > "$D/engine"
 fi
 [[ $ENGINE == qemu || $ENGINE == kvm ]] || die "Moteur inconnu"
 if [[ $ENGINE == kvm ]]; then kvm; fi
 echo "Moteur: $ENGINE (qemu = émulation logicielle, pas KVM)"
}
