#!/bin/bash
source scripts/common.sh
for n in 1 2; do
 img="$D/raid$n.img"
 if [[ ! -f "$img" ]]; then
  truncate -s 4G "$img"
  dev=$(loop "$img")
  printf 'label: dos\n,,fd\n' | sfdisk "$dev"
  partprobe "$dev"; udevadm settle
 fi
done
lsblk

echo '--- Vérification ---'
losetup -j "$D/raid1.img"
losetup -j "$D/raid2.img"
