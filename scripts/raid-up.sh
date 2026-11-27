#!/bin/bash
set -Eeuo pipefail
D=/var/lib/virtuallab
M=/mnt/virtuallab-raid
uuid=$(cat "$D/raid.uuid")
parts=()
for n in 1 2; do
 img="$D/raid$n.img"
 [[ -f $img ]]
 d=$(losetup -j "$img" | cut -d: -f1 | head -1)
 [[ -n $d ]] || d=$(losetup -fP --show "$img")
 udevadm settle
 parts+=("$d"p1)
done
dev=""
for x in /dev/md* /dev/md/*; do
 [[ -b $x ]] || continue
 if mdadm --detail --export "$x" 2>/dev/null | grep -Fxq "MD_UUID=$uuid"; then dev=$x; break; fi
done
if [[ -z $dev ]]; then
 mkdir -p /dev/md
 mdadm --assemble /dev/md/virtuallab --uuid="$uuid" "${parts[@]}"
 dev=/dev/md/virtuallab
fi
mkdir -p "$M"
mountpoint -q "$M" || mount "$dev" "$M"
