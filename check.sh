#!/bin/bash
set -u
export LC_ALL=C
fail=0
check(){ if "$@" >/dev/null 2>&1; then echo "OK : $*"; else echo "NON VALIDÉ : $*"; fail=1; fi; }
echo "=== Recette du parcours principal ==="
check id junior
check systemctl is-active ssh
check systemctl is-active cockpit.socket
check test -c /dev/kvm
check mountpoint -q /mnt/virtuallab-raid
check systemctl is-active virtuallab-raid.service
cat /proc/mdstat
check virsh -c qemu:///system dominfo vl-pc
check virsh -c qemu:///system net-info vl-net
check systemctl is-active nfs-server
check curl -fsS --max-time 10 http://10.77.0.20:8080/
if [[ -r /var/lib/virtuallab/pc.key ]]; then
 sshpc(){ ssh -i /var/lib/virtuallab/pc.key -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/var/lib/virtuallab/known_hosts lab@10.77.0.20 "$@"; }
 check sshpc findmnt /mnt/stockage
 check sshpc sudo lxc-info -n web -sH
 expected=$(sshpc cat /mnt/stockage/index.html 2>/dev/null) || expected=""
 actual=$(curl -fsS --max-time 10 http://10.77.0.20:8080/ 2>/dev/null) || actual=""
 if [[ -n $expected && $expected == "$actual" ]]; then echo "OK : HTTP == fichier NFS"; else echo "NON VALIDÉ : HTTP ne correspond pas au fichier NFS"; fail=1; fi
fi
for n in vl-server vl-xen; do
 if virsh -c qemu:///system dominfo "$n" >/dev/null 2>&1; then echo "$n : définie (OS non vérifié)"; else echo "$n : non préparée"; fi
done
echo "Les accès RDP/VNC, la reconstruction RAID, le redémarrage, TrueNAS et XE nécessitent les contrôles complémentaires du guide."
exit "$fail"
