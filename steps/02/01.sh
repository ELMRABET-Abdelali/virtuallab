#!/bin/bash
source scripts/common.sh
apt-get install -y openssh-server cockpit cockpit-storaged
systemctl enable --now ssh cockpit.socket

echo '--- Vérification ---'
systemctl is-active ssh cockpit.socket
curl -ksSf https://127.0.0.1:9090/ping
