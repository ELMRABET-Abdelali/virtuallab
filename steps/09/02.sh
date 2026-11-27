#!/bin/bash
source scripts/common.sh
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nfs-common'

echo '--- Vérification ---'
pc 'dpkg -s nfs-common | grep Status'
