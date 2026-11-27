#!/bin/bash
source scripts/common.sh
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

echo '--- Vérification ---'
curl -fsS --max-time 30 http://10.77.0.20:8080/
