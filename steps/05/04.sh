#!/bin/bash
source scripts/common.sh
lab_engine
if [[ $ENGINE == kvm ]]; then
 accel=(-enable-kvm -cpu host)
else
 accel=(-accel tcg,thread=multi -cpu qemu64)
fi
if command -v virsh >/dev/null && v dominfo vl-pc >/dev/null 2>&1; then echo "Déjà importée"; exit; fi
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then echo "QEMU déjà actif"; exit; fi
rm -f "$D/qemu.pid"
qemu-system-x86_64 -name vl-pc-manual "${accel[@]}" -m 1536 -smp 2 \
 -drive file="$I/pc.qcow2",format=qcow2,if=virtio \
 -drive file="$I/seed.iso",format=raw,media=cdrom,readonly=on \
 -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0,mac=52:54:00:77:00:20 \
 -vnc 127.0.0.1:5 -daemonize -pidfile "$D/qemu.pid"

echo '--- Vérification ---'
ss -ltn | grep ':5905'
