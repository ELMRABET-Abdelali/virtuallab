#!/bin/bash
source scripts/common.sh
apt-get update
apt-get install -y curl wget nano vim git htop tree sudo openssh-client

echo '--- Vérification ---'
cat /etc/os-release | grep PRETTY_NAME
free -h
df -h /
