#!/bin/bash
source scripts/common.sh
runuser -u junior -- bash -c 'printf "INFO démarrage\nERROR exemple\nINFO fin\n" > ~/WORKSPACE/logs/app.log'
runuser -u junior -- bash -c 'tar -czf ~/WORKSPACE/backup/scripts.tar.gz -C ~/WORKSPACE scripts'

echo '--- Vérification ---'
grep ERROR /home/junior/WORKSPACE/logs/app.log
tar -tzf /home/junior/WORKSPACE/backup/scripts.tar.gz
