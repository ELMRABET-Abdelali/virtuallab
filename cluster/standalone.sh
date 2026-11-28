#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
bash docker-install.sh
for name in vl-portainer vl-apache vl-manual-db vl-manual-pma; do
 if docker container inspect "$name" >/dev/null 2>&1; then echo "Existing lab container: $name; use manual steps, no deletion"; exit 1; fi
done
bash portainer.sh
docker volume create vl-apache
docker run --rm -v vl-apache:/data alpine:3.22 sh -c 'echo "<h1>VirtualLab Docker Apache</h1>" > /data/index.html'
docker run -d --name vl-apache -p 127.0.0.1:8082:80 -v vl-apache:/usr/local/apache2/htdocs:ro httpd:2.4
curl -fsS --retry 8 --retry-connrefused http://127.0.0.1:8082/
docker network create vl-manual
docker volume create vl-manual-db
umask 077
p=/root/vl-cluster-secrets/manual.env
printf 'MARIADB_ROOT_PASSWORD=%s\nMARIADB_PASSWORD=%s\nMARIADB_DATABASE=wordpress\nMARIADB_USER=wordpress\n' "$(openssl rand -hex 20)" "$(openssl rand -hex 20)" > "$p"
docker run -d --name vl-manual-db --network vl-manual --env-file "$p" -v vl-manual-db:/var/lib/mysql mariadb:11.4
docker run -d --name vl-manual-pma --network vl-manual -e PMA_HOST=vl-manual-db -p 127.0.0.1:8083:80 phpmyadmin:5.2-apache
curl -fsS --retry 12 --retry-connrefused http://127.0.0.1:8083/ -o /dev/null
for i in $(seq 1 24); do
 if docker exec vl-manual-db healthcheck.sh --connect --innodb_initialized; then break; fi
 echo "MariaDB initializing ($i/24)"; sleep 5
done
docker exec vl-manual-db sh -c 'mariadb -uwordpress -p"$MARIADB_PASSWORD" wordpress -e "SELECT DATABASE() AS database_name;"'
docker ps
docker network inspect vl-manual --format '{{range .Containers}}{{.Name}} {{end}}'
docker volume ls
bash smoke-compose.sh
