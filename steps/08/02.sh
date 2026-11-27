#!/bin/bash
source scripts/common.sh
pc 'sudo lxc-info -n web -sH | grep -qx RUNNING || sudo lxc-start -n web -d; for i in $(seq 1 60); do sudo lxc-attach -n web -- ip route | grep -q default && break; sleep 2; done; if ! sudo lxc-attach -n web -- dpkg-query -W nginx >/dev/null 2>&1; then sudo lxc-attach -n web -- apt-get update && sudo lxc-attach -n web -- env DEBIAN_FRONTEND=noninteractive apt-get install -y nginx || exit 1; fi; sudo lxc-attach -n web -- systemctl enable --now nginx'

echo '--- Vérification ---'
pc 'sudo lxc-ls --fancy; sudo lxc-attach -n web -- systemctl is-active nginx'
