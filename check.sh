#!/bin/bash
echo "Contrôles réels — pas de simulation"
check(){ if "$@" >/dev/null 2>&1; then echo "OK : $*"; else echo "NON VALIDÉ : $*"; fi; }
check id junior
check systemctl is-active ssh
check systemctl is-active cockpit.socket
check test -c /dev/kvm
check mountpoint -q /mnt/virtuallab-raid
cat /proc/mdstat
check virsh -c qemu:///system dominfo vl-pc
check curl -fsS --max-time 5 http://10.77.0.20:8080/
check virsh -c qemu:///system dominfo vl-server
check virsh -c qemu:///system dominfo vl-xen
echo "TP07/10: définition VM != installation. Vérifier xe et pool/NFS manuellement."
