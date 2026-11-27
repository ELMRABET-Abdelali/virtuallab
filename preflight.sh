#!/bin/bash
cat /etc/os-release
lscpu
free -h
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
df -h /var/lib
systemd-detect-virt || true
ls -l /dev/kvm || echo "KVM indisponible : QEMU TCG (émulation logicielle) sera utilisé"
grep -m1 -oE '\b(vmx|svm)\b' /proc/cpuinfo || true
ip -br addr
