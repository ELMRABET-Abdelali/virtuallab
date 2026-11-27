#!/bin/bash
source scripts/common.sh
install -d -o junior -g junior -m 755 /home/junior/WORKSPACE
install -d -o junior -g junior /home/junior/WORKSPACE/{scripts,logs,backup}

echo '--- Vérification ---'
ls -ld /home/junior/WORKSPACE /home/junior/WORKSPACE/*
runuser -u junior -- test -w /home/junior/WORKSPACE
