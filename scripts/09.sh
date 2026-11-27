#!/bin/bash
source "$(dirname "$0")/common.sh"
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
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nfs-common'
pc 'sudo mkdir -p /mnt/stockage; if ! grep -q " # virtuallab$" /etc/fstab; then echo "10.77.0.1:/mnt/virtuallab-raid/web /mnt/stockage nfs4 defaults,_netdev,nofail 0 0 # virtuallab" | sudo tee -a /etc/fstab; fi; sudo systemctl daemon-reload; mountpoint -q /mnt/stockage || sudo mount /mnt/stockage; cat /mnt/stockage/index.html'
exportfs -v
