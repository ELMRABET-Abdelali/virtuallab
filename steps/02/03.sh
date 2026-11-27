#!/bin/bash
source scripts/common.sh
runuser -u junior -- bash -c 'echo "Bonjour VirtualLab" > ~/WORKSPACE/bonjour.txt'

echo '--- Vérification ---'
cat /home/junior/WORKSPACE/bonjour.txt
