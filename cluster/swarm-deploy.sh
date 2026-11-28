#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
export NFS_IP=${1:?}
umask 077
for name in vl_db vl_db_root; do
 if ! docker secret inspect "$name" >/dev/null 2>&1; then
  [[ -s /root/vl-cluster-secrets/$name ]] || openssl rand -hex 20 > "/root/vl-cluster-secrets/$name"
  docker secret create "$name" "/root/vl-cluster-secrets/$name" >/dev/null
 fi
done
docker stack config -c swarm.yml >/dev/null
docker stack deploy -c swarm.yml vlwp
ready(){
 local expected=$1
 for i in $(seq 1 30); do
  echo "Swarm readiness ($i/30)"
  docker stack services vlwp
  if [[ $(docker service ls --filter name=vlwp_wordpress --format '{{.Replicas}}') == "$expected/$expected" && $(docker service ls --filter name=vlwp_db --format '{{.Replicas}}') == 1/1 ]] && curl -fsSL --max-time 5 http://127.0.0.1:8080/wp-login.php -o /tmp/vl-swarm.html && grep -qi wordpress /tmp/vl-swarm.html; then return 0; fi
  sleep 4
 done
 docker stack ps --no-trunc vlwp
 return 1
}
ready 1
docker service scale vlwp_wordpress=2 --detach=true
ready 2
docker service ps vlwp_wordpress --filter desired-state=running
probe=$(mktemp /srv/vl-cluster/swarm-wp/vl-proof-XXXXXX.txt)
trap 'rm -f -- "$probe"' EXIT
printf 'VirtualLab shared NFS proof\n' > "$probe"
chmod 644 "$probe"
curl -fsS --max-time 10 "http://127.0.0.1:8080/$(basename "$probe")" | grep -Fx 'VirtualLab shared NFS proof'
[[ $(docker service ps vlwp_wordpress --filter desired-state=running --format '{{.Node}}' | sort -u | wc -l) == 2 ]]
bash proxy.sh swarm
curl -fsSL --max-time 10 http://127.0.0.1/wp-login.php -o /dev/null
echo 'PASS Swarm: 2/2 WordPress, 1/1 DB, HTTP proxy'
