#!/bin/bash
source scripts/common.sh
waitpc
pc 'findmnt /mnt/stockage && test -r /mnt/stockage/index.html'
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y lxc lxc-utils lxc-templates nginx'
pc 'sudo systemctl enable --now lxc-net; sudo lxc-info -n web >/dev/null 2>&1 || sudo lxc-create -n web -t download -- --dist ubuntu --release noble --arch amd64'

echo '--- Vérification ---'
pc 'sudo lxc-ls --fancy'
