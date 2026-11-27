#!/bin/bash
source scripts/common.sh
apt-get install -y mdadm
mkdir -p /dev/md "$M"
if [[ ! -s "$D/raid.uuid" ]]; then
 [[ -f "$D/raid1.img" && -f "$D/raid2.img" ]] || die "Faire TP03"
 a="$(loop "$D/raid1.img")p1"; b="$(loop "$D/raid2.img")p1"
 [[ -b $a && -b $b && $a != "$b" ]] || die "Partitions invalides"
 if [[ -n $(blkid -s TYPE -o value "$a" || true) || -n $(blkid -s TYPE -o value "$b" || true) ]]; then die "Signature existante : vérifier"; fi
 mdadm --create /dev/md/virtuallab --name=virtuallab --level=1 --raid-devices=2 "$a" "$b" --run
 mkfs.ext4 -L VL_RAID /dev/md/virtuallab
 mdadm --detail --export /dev/md/virtuallab | sed -n 's/^MD_UUID=//p' > "$D/raid.uuid"
fi

echo '--- Vérification ---'
cat /proc/mdstat
mdadm --detail /dev/md/virtuallab
