#!/bin/bash
source "$(dirname "$0")/scripts/common.sh"
case "$1" in nas) target=10.77.0.10:/mnt/pool/web;; linux) target=10.77.0.1:/mnt/virtuallab-raid/web;; *) die 'nas|linux';; esac
waitpc
pc "sudo mkdir -p /mnt/vl-test; sudo mount -t nfs4 '$target' /mnt/vl-test; if ! test -r /mnt/vl-test/index.html; then sudo umount /mnt/vl-test; exit 1; fi; sudo umount /mnt/vl-test"
pc "sudo systemctl stop vl-web.service; sudo lxc-stop -n web 2>/dev/null || true; sudo umount /mnt/stockage; sudo cp -a /etc/fstab /etc/fstab.vl-prev; sudo sed -i '\| # virtuallab$|s|^[^ ]*|$target|' /etc/fstab; sudo systemctl daemon-reload; if ! sudo mount /mnt/stockage; then sudo cp /etc/fstab.vl-prev /etc/fstab; sudo systemctl daemon-reload; sudo mount /mnt/stockage; sudo systemctl start vl-web.service; exit 1; fi; sudo systemctl start vl-web.service"
curl -fsS http://10.77.0.20:8080/
