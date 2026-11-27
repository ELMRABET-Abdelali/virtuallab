#!/bin/bash
source "$(dirname "$0")/common.sh"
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
install -m 750 "$(dirname "$0")/raid-up.sh" /usr/local/sbin/virtuallab-raid-up
cat > /etc/systemd/system/virtuallab-raid.service <<'EOF'
[Unit]
Description=VirtualLab RAID
After=local-fs.target
Before=nfs-server.service
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/virtuallab-raid-up
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now virtuallab-raid.service
mountpoint -q "$M" || die "RAID non monté"
install -d -o 1000 -g 1000 -m 755 "$M/web"
[[ -f "$M/web/index.html" ]] || printf '<!doctype html><html lang="fr"><meta charset="utf-8"><title>VirtualLab</title><h1>VirtualLab opérationnel</h1><p>RAID → NFS → PC → LXC → Nginx</p></html>\n' > "$M/web/index.html"
chown 1000:1000 "$M/web/index.html"
cat /proc/mdstat
findmnt "$M"
