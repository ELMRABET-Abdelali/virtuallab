#!/bin/bash
source scripts/common.sh
apt-get install -y qemu-system-x86 qemu-utils cloud-image-utils cpu-checker
lab_engine
if [[ $ENGINE == kvm ]]; then
 accel=(-enable-kvm -cpu host)
else
 accel=(-accel tcg,thread=multi -cpu qemu64)
fi

echo '--- Vérification ---'
qemu-system-x86_64 --version
cat "$D/engine"
