#!/bin/bash
source scripts/common.sh
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then
 pid=$(cat "$D/qemu.pid")
 ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo poweroff || true
 for i in $(seq 1 120); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
 ! kill -0 "$pid" 2>/dev/null || die "QEMU encore actif"
fi

echo '--- Vérification ---'
ls -lh "$I/pc.qcow2"
