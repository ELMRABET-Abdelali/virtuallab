#!/bin/bash
source scripts/common.sh
pc 'sudo mkdir -p /mnt/stockage; if ! grep -q " # virtuallab$" /etc/fstab; then echo "10.77.0.1:/mnt/virtuallab-raid/web /mnt/stockage nfs4 defaults,_netdev,nofail 0 0 # virtuallab" | sudo tee -a /etc/fstab; fi; sudo systemctl daemon-reload; mountpoint -q /mnt/stockage || sudo mount /mnt/stockage; cat /mnt/stockage/index.html'
exportfs -v

echo '--- Vérification ---'
pc 'findmnt /mnt/stockage; cat /mnt/stockage/index.html'
