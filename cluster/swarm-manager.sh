#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
manager=${1:?}; worker=${2:?}
[[ $(docker info --format '{{.Swarm.LocalNodeState}}') == inactive ]] || { echo 'Existing swarm: stop, do not overwrite'; exit 1; }
if [[ -s /root/vl-cluster-secrets/compose.env ]]; then docker compose -p vlcompose --env-file /root/vl-cluster-secrets/compose.env -f compose.yml down; fi
for name in vl-apache vl-manual-db vl-manual-pma; do
 if docker container inspect "$name" >/dev/null 2>&1; then docker rm -f "$name"; fi
done
if docker network inspect vl-manual >/dev/null 2>&1; then docker network rm vl-manual; fi
# Preserve manual/Compose data and Portainer.
bash nfs.sh /srv/vl-cluster/swarm-wp "$manager" "$worker"
install -d -m 755 /srv/vl-cluster/swarm-db
docker swarm init --advertise-addr "$manager" --listen-addr "$manager:2377" --data-path-addr "$manager" >/dev/null
install -d -m 700 /root/vl-cluster-secrets
docker info --format '{{.Swarm.NodeID}}' > /root/vl-cluster-secrets/swarm-node
docker node update --label-add vl_db=true self
docker node ls
