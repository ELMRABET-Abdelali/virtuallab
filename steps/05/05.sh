#!/bin/bash
source scripts/common.sh
for i in $(seq 1 150); do
 if ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=3 -p 2222 lab@127.0.0.1 true 2>/dev/null; then ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo cloud-init status --wait; break; fi
 sleep 3
done

echo '--- Vérification ---'
ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=5 -p 2222 lab@127.0.0.1 'hostname; whoami; free -h'
