#!/bin/bash
source scripts/common.sh
v dominfo vl-pc >/dev/null || die "Faire TP06"
waitpc
[[ -f "$I/practice.qcow2" ]] || qemu-img create -f qcow2 "$I/practice.qcow2" 256M

echo '--- Vérification ---'
qemu-img info --force-share "$I/practice.qcow2"
