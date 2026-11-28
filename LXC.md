# Atelier LXC indépendant

Sur Ubuntu 24.04 neuf en root. Ne pas utiliser la même machine que le parcours principal. Les opérations de suppression concernent le clone de démonstration uniquement. Les conteneurs privilégiés sont pour un environnement isolé de confiance.

Installation automatique :
```bash
cd /root && curl -fsSL https://raw.githubusercontent.com/ELMRABET-Abdelali/virtuallab/main/start-lxc.sh -o start-lxc.sh && bash start-lxc.sh
```

## 1. Installer LXC
LXC isole les applications dans des systèmes Linux qui partagent le noyau de l’hôte. Il ne nécessite ni KVM ni une VM imbriquée.

### Installer les outils
```bash
apt update
apt install -y lxc lxc-utils lxc-templates curl rsync
systemctl enable --now lxc-net
```

### Vérifier l’installation
```bash
lxc-start --version
lxc-checkconfig
systemctl is-active lxc-net
ip -br addr show lxcbr0
```

Résultat attendu : Une version LXC, des fonctions du noyau et un pont lxcbr0 actif. L'adresse habituelle du pont est 10.0.3.1/24 ; elle peut varier.



## 2. Explorer les images disponibles
Une image est un modèle de système de fichiers. Nous choisissons Ubuntu 24.04 (noble) amd64 ; Nginx sera installé ensuite. Ce ne sont pas des images Docker.

### Voir les templates locaux
```bash
ls /usr/share/lxc/templates
```

### Lister les images distantes
```bash
lxc-create -n vl-lxc-catalog -t download -- --list
```

Résultat attendu : Le catalogue indique distribution, version, architecture et variantes. Repérer ubuntu / noble / amd64. Aucun conteneur de travail n'est démarré.



## 3. Créer et démarrer web
lxc-create prépare un conteneur arrêté ; lxc-start le lance en arrière-plan. Le stockage dir évite de configurer LVM ou ZFS.

### Créer le conteneur (une seule fois)
```bash
lxc-create -n vl-lxc-web -t download -B dir -- --dist ubuntu --release noble --arch amd64
lxc-ls -f
```

### Démarrer et observer
```bash
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-info -n vl-lxc-web
lxc-ls -f
```

Résultat attendu : vl-lxc-web passe de STOPPED à RUNNING. Son IP privée apparaît après DHCP. Elle n'est pas imposée dans ce TP.



## 4. Entrer dans le conteneur et installer Nginx
lxc-attach exécute une commande dans le conteneur. Nginx est un serveur HTTP ; nous créons notre propre page pour prouver qu'il sert nos fichiers.

### Depuis l’hôte : vérifier l’identité
```bash
lxc-attach -n vl-lxc-web -- hostname
lxc-attach -n vl-lxc-web -- cat /etc/os-release
lxc-attach -n vl-lxc-web -- ip -br addr
```

### Installer et créer la page
```bash
lxc-attach -n vl-lxc-web -- apt-get update
lxc-attach -n vl-lxc-web -- env DEBIAN_FRONTEND=noninteractive apt-get install -y nginx
lxc-attach -n vl-lxc-web -- systemctl enable --now nginx
lxc-attach -n vl-lxc-web -- sh -c 'echo "<h1>Atelier LXC - version 1</h1>" > /var/www/html/index.html'
```

### Vérifier HTTP
```bash
lxc-attach -n vl-lxc-web -- systemctl is-active nginx
IP=$(lxc-info -n vl-lxc-web -iH | grep -m1 -E '^[0-9]+\.')
echo "$IP"
curl -fsS --max-time 10 "http://$IP/"
```

Résultat attendu : active, puis <h1>Atelier LXC - version 1</h1>.

Pour un terminal interactif : lxc-attach -n vl-lxc-web ; puis whoami, hostname, exit. Pour voir la page sur Windows, copier l'IP privée affichée et lancer dans un nouveau terminal : ssh -N -L 8080:IP_DU_CONTENEUR:80 root@IP_DU_SERVEUR. Ouvrir http://localhost:8080. Aucun port public supplémentaire.

## 5. Créer un snapshot
Un snapshot conserve l'état des fichiers et de la configuration à un instant donné. On arrête le conteneur pour éviter une copie incohérente. Avec dir, LXC peut effectuer une copie complète : ce n’est pas instantané et ce n’est pas une sauvegarde hors machine.

### Arrêter et prendre le snapshot
```bash
lxc-stop -n vl-lxc-web -t 30
lxc-info -n vl-lxc-web -s
lxc-snapshot -n vl-lxc-web
```

### Lister les snapshots
```bash
lxc-snapshot -n vl-lxc-web -L
```

Résultat attendu : State: STOPPED et un snapshot nommé snap0 (premier snapshot sur conteneur neuf).



## 6. Modifier l’original puis créer une copie du snapshot
Nous modifions la page originale après la prise du snapshot. La copie doit conserver la version 1, même si l'original a maintenant la version 2.

### Changer l’original
```bash
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-attach -n vl-lxc-web -- sh -c 'echo "<h1>Atelier LXC - version 2</h1>" > /var/www/html/index.html'
lxc-attach -n vl-lxc-web -- cat /var/www/html/index.html
lxc-stop -n vl-lxc-web -t 30
```

### Créer un second conteneur à partir de snap0
```bash
lxc-snapshot -n vl-lxc-web -r snap0 -N vl-lxc-clone
lxc-ls -f
lxc-start -n vl-lxc-clone -d
lxc-wait -n vl-lxc-clone -s RUNNING -t 30
```

### Comparer les versions
```bash
lxc-attach -n vl-lxc-clone -- cat /var/www/html/index.html
lxc-ls -f
```

Résultat attendu : vl-lxc-web STOPPED, vl-lxc-clone RUNNING. Le clone contient version 1, l'original a version 2. On les démarre successivement pour éviter tout conflit d’identité réseau.



## 7. Lister les états et gérer le cycle de vie
RUNNING signifie démarré ; STOPPED signifie arrêté, mais les fichiers restent présents. freeze suspend temporairement les processus.

### Inventaire
```bash
lxc-ls -f
lxc-ls --active
lxc-ls --stopped
lxc-info -n vl-lxc-clone
```

### Suspendre et reprendre le clone
```bash
lxc-freeze -n vl-lxc-clone
lxc-info -n vl-lxc-clone -s
lxc-unfreeze -n vl-lxc-clone
lxc-info -n vl-lxc-clone -s
```

### Arrêter le clone et relancer l’original
```bash
lxc-stop -n vl-lxc-clone -t 30
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-ls -f
```

Résultat attendu : FROZEN puis RUNNING ; à la fin web RUNNING et clone STOPPED.



## 8. Observer le réseau
Le bridge lxcbr0 relie les interfaces virtuelles des conteneurs. LXC classique utilise les outils Linux pour observer réseau et DHCP, pas les commandes lxc network de LXD.

### Sur l’hôte
```bash
ip -br addr
ip route
bridge link
lxc-info -n vl-lxc-web -i
```

### Dans le conteneur
```bash
lxc-attach -n vl-lxc-web -- ip -br addr
lxc-attach -n vl-lxc-web -- ip route
lxc-attach -n vl-lxc-web -- cat /etc/resolv.conf
```

Résultat attendu : Une interface eth0, une IP privée et une route par défaut vers le pont hôte. Pas besoin d’IP publique par conteneur.



## 9. Explorer le stockage et créer un volume partagé
LXC classique conserve un rootfs et une configuration par conteneur. Un bind mount rend un dossier de l'hôte visible dans le conteneur, sans dupliquer les fichiers.

### Lister les fichiers et montages
```bash
lxc-config lxc.lxcpath
ls -ld /var/lib/lxc/vl-lxc-web/{config,rootfs,snaps}
du -sh /var/lib/lxc/vl-lxc-web/rootfs
lxc-attach -n vl-lxc-web -- df -h
lxc-attach -n vl-lxc-web -- findmnt
```

### Créer le dossier partagé et configurer le montage
```bash
lxc-stop -n vl-lxc-web -t 30
install -d -m 755 /srv/vl-lxc-data
echo 'Fichier partage depuis HOST' > /srv/vl-lxc-data/message.txt
printf '\nlxc.mount.entry = /srv/vl-lxc-data mnt/partage none bind,ro,create=dir 0 0\n' >> /var/lib/lxc/vl-lxc-web/config
```

### Démarrer et lire le fichier
```bash
lxc-start -n vl-lxc-web -d
lxc-wait -n vl-lxc-web -s RUNNING -t 30
lxc-attach -n vl-lxc-web -- findmnt /mnt/partage
lxc-attach -n vl-lxc-web -- cat /mnt/partage/message.txt
```

Résultat attendu : /mnt/partage est monté en lecture seule et affiche le fichier de l'hôte. Le dossier externe n'est pas inclus dans le snapshot du rootfs.

Ne pas répéter l’ajout de lxc.mount.entry. Les volumes de LXD/Incus sont une autre abstraction.

## 10. Supprimer uniquement le clone et vérifier le résultat final
lxc-destroy supprime définitivement les fichiers du conteneur nommé. On ne supprime que le clone d'exercice arrêté, et on conserve web et snap0.

### Confirmer l’état puis supprimer le clone
```bash
lxc-info -n vl-lxc-clone -s
lxc-destroy -n vl-lxc-clone
lxc-ls -f
lxc-snapshot -n vl-lxc-web -L
```

### Vérifier le site original
```bash
lxc-attach -n vl-lxc-web -- cat /var/www/html/index.html
lxc-attach -n vl-lxc-web -- cat /mnt/partage/message.txt
IP=$(lxc-info -n vl-lxc-web -iH | grep -m1 -E '^[0-9]+\.')
echo "Site : http://$IP/"
curl -fsS --max-time 10 "http://$IP/"
```

Résultat attendu : Seul vl-lxc-web reste RUNNING parmi les deux conteneurs d'exercice, snap0 est conservé, le site retourne version 2 et le volume partagé fonctionne.

Option de nettoyage final uniquement si demandé : lxc-snapshot -n vl-lxc-web -d snap0 ; lxc-stop -n vl-lxc-web -t 30 ; lxc-destroy -n vl-lxc-web. Ces opérations sont irréversibles, elles ne sont pas exécutées automatiquement.

Interface graphique : LXD est distinct du LXC classique. Voir https://canonical.com/lxd/docs/v5.21/tutorial/first_steps/.
