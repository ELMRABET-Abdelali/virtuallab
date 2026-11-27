#!/bin/bash
set -u
export LC_ALL=C
fail=0
check(){ if "$@" >/dev/null 2>&1; then echo "OK : $*"; else echo "NON VALIDÉ : $*"; fail=1; fi; }
echo "=== Recette du parcours principal ==="
check id junior
check systemctl is-active ssh
check systemctl is-active cockpit.socket
if [[ -c /dev/kvm ]]; then echo "INFO : KVM exposé"; else echo "INFO : KVM absent, QEMU TCG"; fi
virsh -c qemu:///system dumpxml vl-pc | head -n 1
check mountpoint -q /mnt/virtuallab-raid
check systemctl is-active virtuallab-raid.service
cat /proc/mdstat
check virsh -c qemu:///system dominfo vl-pc
check virsh -c qemu:///system net-info vl-net
check systemctl is-active nfs-server
check curl -fsS --max-time 30 http://10.77.0.20:8080/
if [[ -r /var/lib/virtuallab/pc.key ]]; then
 sshpc(){ ssh -i /var/lib/virtuallab/pc.key -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/var/lib/virtuallab/known_hosts lab@10.77.0.20 "$@"; }
 check sshpc findmnt /mnt/stockage
 check sshpc "sudo lxc-info -n web -sH | grep -qx RUNNING"
 expected=$(sshpc cat /mnt/stockage/index.html 2>/dev/null) || expected=""
 actual=$(curl -fsS --max-time 30 http://10.77.0.20:8080/ 2>/dev/null) || actual=""
 if [[ -n $expected && $expected == "$actual" ]]; then echo "OK : HTTP == fichier NFS"; else echo "NON VALIDÉ : HTTP ne correspond pas au fichier NFS"; fail=1; fi
fi
check virsh -c qemu:///system domblkinfo vl-pc vdb
echo "RDP/VNC, reconstruction RAID et redémarrage : voir guide. TrueNAS/XE hors parcours léger."
exit "$fail"
