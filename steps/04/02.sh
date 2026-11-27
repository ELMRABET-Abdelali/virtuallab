#!/bin/bash
source scripts/common.sh
install -m 750 scripts/raid-up.sh /usr/local/sbin/virtuallab-raid-up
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

echo '--- Vérification ---'
findmnt /mnt/virtuallab-raid
systemctl is-active virtuallab-raid.service
