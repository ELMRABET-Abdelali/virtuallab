#!/bin/bash
source scripts/common.sh
apt-get install -y fdisk gdisk parted e2fsprogs
# Seulement les images du lab, jamais un disque système.

echo '--- Vérification ---'
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
