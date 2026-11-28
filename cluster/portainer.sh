#!/bin/bash
set -Eeuo pipefail
umask 077
install -d -m 700 /root/vl-cluster-secrets
[[ -s /root/vl-cluster-secrets/portainer ]] || openssl rand -hex 18 > /root/vl-cluster-secrets/portainer
docker volume create vl-portainer
docker run -d --name vl-portainer --restart=unless-stopped -p 9443:9443 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v vl-portainer:/data \
  -v /root/vl-cluster-secrets/portainer:/run/portainer-password:ro \
  portainer/portainer-ce:lts --admin-password-file /run/portainer-password
echo "Portainer CE: https://WORKER1_PUBLIC_IP:9443 — admin"
echo "Read initial password locally: cat /root/vl-cluster-secrets/portainer"
