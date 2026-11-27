#!/bin/bash
source scripts/common.sh
pc 'sudo lxc-stop -n web; sudo grep -q "^lxc.mount.entry = /mnt/stockage " /var/lib/lxc/web/config || echo "lxc.mount.entry = /mnt/stockage var/www/html none bind,ro,create=dir 0 0" | sudo tee -a /var/lib/lxc/web/config; sudo lxc-start -n web -d'

echo '--- Vérification ---'
pc 'sudo lxc-attach -n web -- cat /var/www/html/index.html'
