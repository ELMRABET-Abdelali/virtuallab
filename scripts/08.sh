#!/bin/bash
source "$(dirname "$0")/common.sh"
waitpc
pc 'findmnt /mnt/stockage && test -r /mnt/stockage/index.html'
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y lxc lxc-utils lxc-templates nginx'
pc 'sudo systemctl enable --now lxc-net; sudo lxc-info -n web >/dev/null 2>&1 || sudo lxc-create -n web -t download -- --dist ubuntu --release noble --arch amd64'
# D'abord installer Nginx sur le système local du conteneur, puis monter le partage en lecture seule.
pc 'sudo lxc-info -n web -sH | grep -qx RUNNING || sudo lxc-start -n web -d; for i in $(seq 1 60); do sudo lxc-attach -n web -- ip route | grep -q default && break; sleep 2; done; if ! sudo lxc-attach -n web -- dpkg-query -W nginx >/dev/null 2>&1; then sudo lxc-attach -n web -- apt-get update && sudo lxc-attach -n web -- env DEBIAN_FRONTEND=noninteractive apt-get install -y nginx || exit 1; fi; sudo lxc-attach -n web -- systemctl enable --now nginx'
pc 'sudo lxc-stop -n web; sudo grep -q "^lxc.mount.entry = /mnt/stockage " /var/lib/lxc/web/config || echo "lxc.mount.entry = /mnt/stockage var/www/html none bind,ro,create=dir 0 0" | sudo tee -a /var/lib/lxc/web/config; sudo lxc-start -n web -d'
pc 'sudo tee /usr/local/sbin/vl-web-proxy >/dev/null <<EOF
#!/bin/bash
set -eu
ip=""
for i in \$(seq 1 60); do ip=\$(lxc-info -n web -iH | grep -m1 -E "^[0-9]+\\." || true); [ -z "\$ip" ] || break; sleep 2; done
[ -n "\$ip" ]
printf "server { listen 8080; server_name _; location / { proxy_pass http://%s:80; } }\n" "\$ip" > /etc/nginx/sites-available/virtuallab
ln -sfn /etc/nginx/sites-available/virtuallab /etc/nginx/sites-enabled/virtuallab
nginx -t
systemctl reload nginx
EOF
sudo chmod 750 /usr/local/sbin/vl-web-proxy
sudo /usr/local/sbin/vl-web-proxy'
pc 'sudo tee /etc/systemd/system/vl-web.service >/dev/null <<EOF
[Unit]
Description=VirtualLab LXC web
Wants=network-online.target
After=network-online.target lxc-net.service nginx.service
RequiresMountsFor=/mnt/stockage
[Service]
Type=oneshot
ExecStartPre=/usr/bin/mountpoint -q /mnt/stockage
ExecStart=/bin/bash -c "lxc-info -n web -sH | grep -qx RUNNING || lxc-start -n web -d"
ExecStart=/usr/local/sbin/vl-web-proxy
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now vl-web.service'
curl -fsS --max-time 30 --retry 10 --retry-connrefused http://10.77.0.20:8080/
