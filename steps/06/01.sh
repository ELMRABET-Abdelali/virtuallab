#!/bin/bash
source scripts/common.sh
apt-get install -y libvirt-daemon-system libvirt-clients virtinst cockpit-machines virt-manager
systemctl enable --now libvirtd

echo '--- Vérification ---'
systemctl is-active libvirtd
v list --all
