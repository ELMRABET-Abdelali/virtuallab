#!/bin/bash
source scripts/common.sh
install -d -m 700 -o junior -g junior /home/junior/.ssh
touch /home/junior/.ssh/authorized_keys
chown junior:junior /home/junior/.ssh/authorized_keys
chmod 600 /home/junior/.ssh/authorized_keys

echo '--- Vérification ---'
ls -ld /home/junior/.ssh
ls -l /home/junior/.ssh/authorized_keys
