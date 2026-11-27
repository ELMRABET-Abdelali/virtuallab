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
wait_guest(){
 local host=$1 port=$2 budget=${LAB_BOOT_TIMEOUT:-60} remaining elapsed start=$SECONDS output
 [[ $budget =~ ^[1-9][0-9]*$ ]] && (( budget <= 600 )) || die "LAB_BOOT_TIMEOUT invalide (1 à 600 s)"
 local -a opts=(-i "$D/pc.key" -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=3 -p "$port" "lab@$host")
 while (( SECONDS-start < budget )); do
  elapsed=$((SECONDS-start)); remaining=$((budget-elapsed))
  echo "PC : vérification SSH ($elapsed/$budget s) sur $host:$port"
  if output=$(timeout --kill-after=1s "$((remaining<5?remaining:5))" ssh "${opts[@]}" 'sudo cloud-init status' 2>&1); then
   printf '%s\n' "$output"
   if grep -qx 'status: done' <<< "$output"; then return 0; fi
  else
   printf '%s\n' "$output"
  fi
  if (( SECONDS-start < budget )); then sleep 2; fi
 done
 echo "Diagnostic : PC non prête après $budget secondes. Aucun disque supprimé. La VM reste démarrée." >&2
 ss -ltn | grep -E ':2222|:5905' || true
 if [[ -s "$D/qemu.pid" ]]; then ps -p "$(cat "$D/qemu.pid")" -o pid,etime,%cpu,%mem,stat || true; fi
 if command -v virsh >/dev/null; then v list --all || true; fi
 echo "Observer la console VNC sur 5905, puis relancer uniquement l'étape interrompue." >&2
 return 1
}
waitpc(){ wait_guest 10.77.0.20 22; }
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
