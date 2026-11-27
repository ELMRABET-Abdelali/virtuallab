#!/bin/bash
source scripts/common.sh
wait_guest 127.0.0.1 2222
echo '--- Vérification ---'
timeout 10 ssh -i "$D/pc.key" -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=5 -p 2222 lab@127.0.0.1 'hostname; whoami; free -h'
