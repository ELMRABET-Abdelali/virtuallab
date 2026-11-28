#!/bin/bash
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
phase=${1:?}
shift
apt-get update
apt-get install -y nginx
if [[ $phase == swarm ]]; then
 upstream='server 127.0.0.1:8080;'
elif [[ $phase == k8s ]]; then
 upstream="server $1:30080; server $2:30080;"
else exit 1; fi
cat > /etc/nginx/sites-available/vl-cluster <<EOF
upstream vl_wordpress { $upstream }
server {
 listen 80 default_server;
 server_name _;
 location / {
  proxy_pass http://vl_wordpress;
  proxy_set_header Host \$http_host;
  proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
  proxy_set_header X-Forwarded-Proto \$scheme;
 }
}
EOF
# Dedicated lab machine only. Refuse unrelated nginx sites.
for s in /etc/nginx/sites-enabled/*; do
 [[ ! -e "$s" || $(basename "$s") == default || $(basename "$s") == vl-cluster ]] || { echo "Existing nginx site: $s"; exit 1; }
done
rm -f /etc/nginx/sites-enabled/default
ln -sfn /etc/nginx/sites-available/vl-cluster /etc/nginx/sites-enabled/vl-cluster
nginx -t
systemctl enable --now nginx
systemctl reload nginx
