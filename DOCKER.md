# Atelier Docker et Swarm

Ubuntu 24.04 dédié, VPC privé, consulter les règles de pare-feu sur la plateforme. Tests multi-VM nécessaires.

## 1. Installer Docker
WORKER1 · root

Docker Engine exécute les conteneurs ; le client Docker pilote le daemon. Compose est un plugin.

### Préparer les fichiers du TP
```bash
apt update
apt install -y git curl ca-certificates
if [ -d /root/virtuallab/.git ]; then
  git -C /root/virtuallab pull --ff-only
else
  git clone https://github.com/ELMRABET-Abdelali/virtuallab.git /root/virtuallab
fi
cd /root/virtuallab/cluster
```

### Ajouter le dépôt officiel
```bash
apt update
apt install -y ca-certificates curl openssl nfs-common
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable" > /etc/apt/sources.list.d/docker.list
apt update
```

### Installer et vérifier
```bash
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
docker version
docker compose version
docker run --rm hello-world
```

Résultat attendu : Hello from Docker!, Client et Server, version Compose.

## 2. Portainer CE
WORKER1 · root puis navigateur

Le socket permet à Portainer de gérer Docker. Le volume conserve la configuration. Le mot de passe admin est une clé aléatoire privée, pas une licence : CE n'en exige pas.

### Préparer le volume et le mot de passe
```bash
umask 077
install -d -m 700 /root/vl-cluster-secrets
openssl rand -hex 18 > /root/vl-cluster-secrets/portainer
docker volume create vl-portainer
```

### Démarrer Portainer
```bash
docker run -d --name vl-portainer --restart=unless-stopped -p 9443:9443 \
 -v /var/run/docker.sock:/var/run/docker.sock \
 -v vl-portainer:/data \
 -v /root/vl-cluster-secrets/portainer:/run/portainer-password:ro \
 portainer/portainer-ce:lts --admin-password-file /run/portainer-password
```

### Vérifier et récupérer le mot de passe localement
```bash
docker ps --filter name=vl-portainer
curl -kfsS https://127.0.0.1:9443/api/status
cat /root/vl-cluster-secrets/portainer
```

Résultat attendu : Ouvrir https://WORKER1_PUBLIC_IP:9443 après avoir autorisé votre IP uniquement au pare-feu. Login admin + mot de passe généré. Choisir l'environnement local. Certificat auto-signé : vérifier l'hôte.

## 3. Apache : conteneur et volume
WORKER1 · terminal ou Portainer

Le volume est indépendant du cycle de vie du conteneur. On crée un fichier, puis on démontre sa persistance.

### Préparer une page
```bash
docker volume create vl-apache
docker run --rm -v vl-apache:/data alpine:3.22 sh -c 'echo "<h1>VirtualLab Docker Apache</h1>" > /data/index.html'
```

### Créer et vérifier Apache
```bash
docker run -d --name vl-apache -p 127.0.0.1:8082:80 -v vl-apache:/usr/local/apache2/htdocs:ro httpd:2.4
docker ps
curl -fsS http://127.0.0.1:8082/
```

### Supprimer puis recréer le conteneur
```bash
docker stop vl-apache
docker rm vl-apache
docker run -d --name vl-apache -p 127.0.0.1:8082:80 -v vl-apache:/usr/local/apache2/htdocs:ro httpd:2.4
docker volume inspect vl-apache
curl -fsS http://127.0.0.1:8082/
```

Résultat attendu : Même page HTML après recréation. Tunnel Windows : ssh -N -L 8082:127.0.0.1:8082 root@WORKER1_PUBLIC_IP ; navigateur http://localhost:8082.

## 4. MariaDB + phpMyAdmin à la main
WORKER1 · terminal ou Portainer

Le réseau bridge fournit la résolution des noms. MariaDB ne publie aucun port ; phpMyAdmin accède à la base par son nom.

### Créer réseau, volume et identifiants
```bash
docker network create vl-manual
docker volume create vl-manual-db
umask 077
p=/root/vl-cluster-secrets/manual.env
printf 'MARIADB_ROOT_PASSWORD=%s\nMARIADB_PASSWORD=%s\nMARIADB_DATABASE=wordpress\nMARIADB_USER=wordpress\n' "$(openssl rand -hex 20)" "$(openssl rand -hex 20)" > "$p"
```

### Lancer les deux conteneurs
```bash
docker run -d --name vl-manual-db --network vl-manual --env-file "$p" -v vl-manual-db:/var/lib/mysql mariadb:11.4
docker run -d --name vl-manual-pma --network vl-manual -e PMA_HOST=vl-manual-db -p 127.0.0.1:8083:80 phpmyadmin:5.2-apache
```

### Contrôler la base et le réseau
```bash
docker network inspect vl-manual
docker exec vl-manual-db healthcheck.sh --connect --innodb_initialized
docker exec vl-manual-db sh -c 'mariadb -uwordpress -p"$MARIADB_PASSWORD" wordpress -e "SELECT DATABASE();"'
curl -fsS http://127.0.0.1:8083/ -o /dev/null
```

Résultat attendu : Attendre la base prête ; résultat SQL wordpress. Tunnel local 8083, phpMyAdmin : utilisateur wordpress et mot de passe MARIADB_PASSWORD du fichier privé.

## 5. Docker Compose : WordPress
WORKER1 · dossier cluster

Le YAML décrit trois services, un réseau et deux volumes. WordPress contient Apache ; MariaDB est privé.

### Créer les secrets de cours et lire le fichier
```bash
cd /root/virtuallab/cluster
umask 077
test -s /root/vl-cluster-secrets/compose.env || printf 'DB_PASSWORD=%s\nDB_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 20)" "$(openssl rand -hex 20)" > /root/vl-cluster-secrets/compose.env
cat compose.yml
docker compose -p vlcompose --env-file /root/vl-cluster-secrets/compose.env -f compose.yml config --quiet
```

### Démarrer et vérifier
```bash
docker compose -p vlcompose --env-file /root/vl-cluster-secrets/compose.env -f compose.yml up -d --wait
docker compose -p vlcompose --env-file /root/vl-cluster-secrets/compose.env -f compose.yml ps
docker volume ls
docker network ls
curl -fsSL http://127.0.0.1:8080/wp-login.php -o /dev/null
```

Résultat attendu : 3 services, volumes db/wp et réseau backend. Tunnel local 8080 WordPress et 8081 phpMyAdmin. Faire l'installation WordPress dans le navigateur et créer un article.

## 6. Créer Swarm à deux nœuds
WORKER1 manager + WORKER2 worker

L'ancien exercice Compose est arrêté sans supprimer ses volumes. Les nœuds communiquent par leurs IP VPC ; l'hôte manager exporte le dossier NFS.

### Sur worker2 : cloner le dépôt comme à l'étape 1 puis installer
```bash
cd /root/virtuallab/cluster
bash docker-install.sh
hostnamectl set-hostname vl-worker2
```

### Sur worker1 : initialiser
```bash
hostnamectl set-hostname vl-worker1
cd /root/virtuallab/cluster
bash swarm-manager.sh WORKER1_PRIVATE_IP WORKER2_PRIVATE_IP
docker swarm join-token worker
```

### Sur worker2 : joindre avec le vrai jeton
```bash
docker swarm join --token JETON_WORKER --advertise-addr WORKER2_PRIVATE_IP --listen-addr WORKER2_PRIVATE_IP:2377 --data-path-addr WORKER2_PRIVATE_IP WORKER1_PRIVATE_IP:2377
install -d -m 700 /root/vl-cluster-secrets
docker info --format '{{.Swarm.NodeID}}' > /root/vl-cluster-secrets/swarm-node
```

### Sur worker1 : vérifier
```bash
docker node ls
docker network ls
exportfs -v
```

Résultat attendu : Deux nœuds Ready, un Leader, un worker. NFS limité aux deux IP privées. Jeton Swarm confidentiel.

## 7. Stack WordPress sur les deux machines
WORKER1 manager

Deux réplicas WordPress partagent le NFS. Une seule base MariaDB reste sur le disque de worker1. Le script attend la première réplique avant de lancer la seconde.

### Déployer la stack
```bash
cd /root/virtuallab/cluster
cat swarm.yml
bash swarm-deploy.sh WORKER1_PRIVATE_IP
```

### Observer la distribution
```bash
docker stack services vlwp
docker service ps vlwp_wordpress
docker secret ls
curl -fsSL http://127.0.0.1/wp-login.php -o /dev/null
```

### Démonstration de scaling
```bash
docker service scale vlwp_wordpress=1
docker service ps vlwp_wordpress
docker service scale vlwp_wordpress=2
docker service ps vlwp_wordpress
```

Résultat attendu : WordPress 2/2, une tâche par nœud ; DB 1/1. Le script teste un fichier écrit sur NFS et lu via HTTP. Site http://WORKER1_PUBLIC_IP/. Portainer peut inspecter le manager local ; ne pas exposer Docker API ou DB.
