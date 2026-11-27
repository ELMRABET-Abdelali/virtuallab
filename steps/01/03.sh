#!/bin/bash
source scripts/common.sh
install -d -o junior -g junior /home/junior/WORKSPACE/{scripts,logs,backup}

echo '--- Vérification ---'
ls -ld /home/junior/WORKSPACE/*
