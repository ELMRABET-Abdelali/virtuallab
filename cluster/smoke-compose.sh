#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
umask 077
install -d -m 700 /root/vl-cluster-secrets
envfile=/root/vl-cluster-secrets/compose.env
if [[ ! -s $envfile ]]; then
 printf 'DB_PASSWORD=%s\nDB_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 20)" "$(openssl rand -hex 20)" > "$envfile"
fi
docker compose -p vlcompose --env-file "$envfile" -f compose.yml up -d --wait --wait-timeout 180
for i in $(seq 1 24); do
 if curl -fsS -L --max-time 5 http://127.0.0.1:8080/wp-login.php -o /tmp/vl-wp.html && grep -qi wordpress /tmp/vl-wp.html; then
  curl -fsS --max-time 10 http://127.0.0.1:8081/ -o /dev/null
  docker compose -p vlcompose --env-file "$envfile" -f compose.yml ps
  echo "PASS: WordPress and phpMyAdmin HTTP"
  exit 0
 fi
 echo "WordPress initialization ($i/24)"; sleep 5
done
docker compose -p vlcompose --env-file "$envfile" -f compose.yml ps
exit 1
