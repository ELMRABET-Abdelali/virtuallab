#!/bin/bash
source scripts/common.sh
for name in mbr gpt; do
 img="$D/$name.img"
 table=dos; [[ $name != gpt ]] || table=gpt
 if [[ ! -f "$img" ]]; then
  truncate -s 256M "$img"
  dev=$(loop "$img")
  printf 'label: %s\n,100M,L\n,,L\n' "$table" | sfdisk "$dev"
  partprobe "$dev"; udevadm settle
  mkfs.ext4 -q "$dev"p1
  mkfs.ext4 -q "$dev"p2
 fi
 dev=$(loop "$img")
 fdisk -l "$dev"
 mkdir -p "/mnt/virtuallab-$name"
 mountpoint -q "/mnt/virtuallab-$name" || mount "$dev"p1 "/mnt/virtuallab-$name"
 echo "Partition $name" > "/mnt/virtuallab-$name/test.txt"
done

echo '--- Vérification ---'
findmnt /mnt/virtuallab-mbr
findmnt /mnt/virtuallab-gpt
cat /mnt/virtuallab-mbr/test.txt
cat /mnt/virtuallab-gpt/test.txt
