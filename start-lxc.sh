#!/bin/bash
# Atelier indépendant. Une machine Ubuntu 24.04 neuve.
set -Eeuo pipefail
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
[[ $EUID == 0 ]] || { echo 'Exécuter en root'; exit 1; }
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 && $(uname -m) == x86_64 ]] || { echo 'Ubuntu 24.04 x86-64 requis'; exit 1; }
[[ ! -e /var/lib/lxc/vl-lxc-web && ! -e /var/lib/lxc/vl-lxc-clone && ! -e /var/lib/lxc/vl-lxc-catalog && ! -e /srv/vl-lxc-data ]] || { echo 'Des ressources du TP existent déjà : utiliser les commandes manuelles, aucun effacement automatique.'; exit 1; }
exec > >(tee -a /var/log/virtuallab-lxc.log) 2>&1
trap 'echo "ECHEC ligne $LINENO — consulter /var/log/virtuallab-lxc.log"; exit 1' ERR
wait_ip(){ local name=$1 ip; for i in $(seq 1 20); do ip=$(lxc-info -n "$name" -iH | grep -m1 -E '^[0-9]+\.' || true); if [[ -n $ip ]]; then echo "$ip"; return 0; fi; echo "Attente adresse IP ($i/20)" >&2; sleep 2; done; return 1; }

echo '\n=== ETAPE 1 : Installer LXC ==='
echo 'Installer les outils'
apt update
apt install -y lxc lxc-utils lxc-templates curl rsync
systemctl enable --now lxc-net
echo 'Vérifier l’installation'
lxc-start --version
lxc-checkconfig
systemctl is-active lxc-net
ip -br addr show lxcbr0
echo 'PASS étape 1'

echo '\n=== ETAPE 2 : Explorer les images disponibles ==='
echo 'Voir les templates locaux'
ls /usr/share/lxc/templates
echo 'Lister les images distantes'
timeout 60 lxc-create -n vl-lxc-catalog -t download -- --list
echo 'PASS étape 2'

echo '\n=== ETAPE 3 : Créer et démarrer web ==='
echo 'Créer le conteneur (une seule fois)'
lxc-create -n vl-lxc-web -t download -B dir -- --dist ubuntu --release noble --arch amd64
lxc-ls -f
echo 'Démarrer et observer'
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-info -n vl-lxc-web
lxc-ls -f
echo 'PASS étape 3'

echo '\n=== ETAPE 4 : Entrer dans le conteneur et installer Nginx ==='
echo 'Depuis l’hôte : vérifier l’identité'
wait_ip vl-lxc-web
lxc-attach -n vl-lxc-web -- hostname
lxc-attach -n vl-lxc-web -- cat /etc/os-release
lxc-attach -n vl-lxc-web -- ip -br addr
echo 'Installer et créer la page'
lxc-attach -n vl-lxc-web -- apt-get update
lxc-attach -n vl-lxc-web -- env DEBIAN_FRONTEND=noninteractive apt-get install -y nginx
lxc-attach -n vl-lxc-web -- systemctl enable --now nginx
lxc-attach -n vl-lxc-web -- sh -c 'echo "<h1>Atelier LXC - version 1</h1>" > /var/www/html/index.html'
echo 'Vérifier HTTP'
lxc-attach -n vl-lxc-web -- systemctl is-active nginx
IP=$(wait_ip vl-lxc-web)
echo "$IP"
curl -fsS --max-time 10 "http://$IP/"
lxc-attach -n vl-lxc-web -- grep -F 'version 1' /var/www/html/index.html
echo 'PASS étape 4'

echo '\n=== ETAPE 5 : Créer un snapshot ==='
echo 'Arrêter et prendre le snapshot'
lxc-stop -n vl-lxc-web -t 30
lxc-info -n vl-lxc-web -s
lxc-snapshot -n vl-lxc-web
echo 'Lister les snapshots'
lxc-snapshot -n vl-lxc-web -L
lxc-snapshot -n vl-lxc-web -L | grep -w snap0
echo 'PASS étape 5'

echo '\n=== ETAPE 6 : Modifier l’original puis créer une copie du snapshot ==='
echo 'Changer l’original'
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-attach -n vl-lxc-web -- sh -c 'echo "<h1>Atelier LXC - version 2</h1>" > /var/www/html/index.html'
lxc-attach -n vl-lxc-web -- cat /var/www/html/index.html
lxc-stop -n vl-lxc-web -t 30
echo 'Créer un second conteneur à partir de snap0'
lxc-snapshot -n vl-lxc-web -r snap0 -N vl-lxc-clone
lxc-ls -f
lxc-start -n vl-lxc-clone -d
lxc-wait -n vl-lxc-clone -s RUNNING -t 30
echo 'Comparer les versions'
lxc-attach -n vl-lxc-clone -- cat /var/www/html/index.html
lxc-ls -f
lxc-attach -n vl-lxc-clone -- grep -F 'version 1' /var/www/html/index.html
echo 'PASS étape 6'

echo '\n=== ETAPE 7 : Lister les états et gérer le cycle de vie ==='
echo 'Inventaire'
lxc-ls -f
lxc-ls --active
lxc-ls --stopped
lxc-info -n vl-lxc-clone
echo 'Suspendre et reprendre le clone'
lxc-freeze -n vl-lxc-clone
lxc-info -n vl-lxc-clone -s
lxc-unfreeze -n vl-lxc-clone
lxc-info -n vl-lxc-clone -s
echo 'Arrêter le clone et relancer l’original'
lxc-stop -n vl-lxc-clone -t 30
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-ls -f
test "$(lxc-info -n vl-lxc-clone -sH)" = STOPPED
test "$(lxc-info -n vl-lxc-web -sH)" = RUNNING
echo 'PASS étape 7'

echo '\n=== ETAPE 8 : Observer le réseau ==='
echo 'Sur l’hôte'
ip -br addr
ip route
bridge link
lxc-info -n vl-lxc-web -i
echo 'Dans le conteneur'
lxc-attach -n vl-lxc-web -- ip -br addr
lxc-attach -n vl-lxc-web -- ip route
lxc-attach -n vl-lxc-web -- cat /etc/resolv.conf
echo 'PASS étape 8'

echo '\n=== ETAPE 9 : Explorer le stockage et créer un volume partagé ==='
echo 'Lister les fichiers et montages'
lxc-config lxc.lxcpath
ls -ld /var/lib/lxc/vl-lxc-web/{config,rootfs,snaps}
du -sh /var/lib/lxc/vl-lxc-web/rootfs
lxc-attach -n vl-lxc-web -- df -h
lxc-attach -n vl-lxc-web -- findmnt
echo 'Créer le dossier partagé et configurer le montage'
lxc-stop -n vl-lxc-web -t 30
install -d -m 755 /srv/vl-lxc-data
echo 'Fichier partage depuis HOST' > /srv/vl-lxc-data/message.txt
printf '\nlxc.mount.entry = /srv/vl-lxc-data mnt/partage none bind,ro,create=dir 0 0\n' >> /var/lib/lxc/vl-lxc-web/config
echo 'Démarrer et lire le fichier'
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-attach -n vl-lxc-web -- findmnt /mnt/partage
lxc-attach -n vl-lxc-web -- cat /mnt/partage/message.txt
echo 'PASS étape 9'

echo '\n=== ETAPE 10 : Supprimer uniquement le clone et vérifier le résultat final ==='
echo 'Confirmer l’état puis supprimer le clone'
lxc-info -n vl-lxc-clone -s
lxc-destroy -n vl-lxc-clone
lxc-ls -f
lxc-snapshot -n vl-lxc-web -L
echo 'Vérifier le site original'
lxc-attach -n vl-lxc-web -- cat /var/www/html/index.html
lxc-attach -n vl-lxc-web -- cat /mnt/partage/message.txt
IP=$(wait_ip vl-lxc-web)
echo "Site : http://$IP/"
curl -fsS --max-time 10 "http://$IP/"
test ! -e /var/lib/lxc/vl-lxc-clone
curl -fsS --max-time 10 "http://$IP/" | grep -F 'version 2'
lxc-attach -n vl-lxc-web -- grep -F 'Fichier partage depuis HOST' /mnt/partage/message.txt
echo 'PASS étape 10'
echo 'RESULTAT : atelier LXC terminé ; web actif et snapshot conservé.'
echo "Depuis Windows : ssh -N -L 8080:$IP:80 root@IP_DU_SERVEUR"
echo 'Puis http://localhost:8080'
