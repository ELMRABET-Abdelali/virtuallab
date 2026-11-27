#!/bin/bash
source scripts/common.sh
mountpoint -q "$M" || die "Faire TP04"
waitpc
apt-get install -y nfs-kernel-server
install -d /etc/exports.d /etc/systemd/system/nfs-server.service.d
printf '%s/web 10.77.0.20(rw,sync,root_squash,no_subtree_check)\n' "$M" > /etc/exports.d/virtuallab.exports
cat > /etc/systemd/system/nfs-server.service.d/virtuallab.conf <<'EOF'
[Unit]
Requires=virtuallab-raid.service
After=virtuallab-raid.service
EOF
systemctl daemon-reload
systemctl enable --now nfs-server
exportfs -ra

echo '--- Vérification ---'
exportfs -v
systemctl is-active nfs-server
