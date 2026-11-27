#!/bin/bash
source "$(dirname "$0")/common.sh"
apt-get install -y openssh-server cockpit cockpit-storaged
systemctl enable --now ssh cockpit.socket
if [[ "${LAB_DESKTOP:-0}" == 1 ]]; then
 apt-get install -y xfce4 xrdp xorgxrdp tigervnc-standalone-server dbus-x11
 printf 'xfce4-session\n' > /home/junior/.xsession
 chown junior:junior /home/junior/.xsession
 sed -i -E '0,/^port=3389$/s//port=tcp:\/\/127.0.0.1:3389/' /etc/xrdp/xrdp.ini
 adduser xrdp ssl-cert
 systemctl restart xrdp
fi
ss -ltn
echo "SSH/SFTP port 22, Cockpit via tunnel 9090; bureau optionnel."
