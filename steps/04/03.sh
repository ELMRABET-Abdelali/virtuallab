#!/bin/bash
source scripts/common.sh
install -d -o 1000 -g 1000 -m 755 "$M/web"
[[ -f "$M/web/index.html" ]] || printf '<!doctype html><html lang="fr"><meta charset="utf-8"><title>VirtualLab</title><h1>VirtualLab opérationnel</h1><p>RAID → NFS → PC → LXC → Nginx</p></html>\n' > "$M/web/index.html"
chown 1000:1000 "$M/web/index.html"
cat /proc/mdstat
findmnt "$M"

echo '--- Vérification ---'
cat /mnt/virtuallab-raid/web/index.html
cat /proc/mdstat
