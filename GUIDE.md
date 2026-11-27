# Guide VirtualLab — objectif 3 heures
Version de développement, résultats attendus (non mesurés). Ordre pédagogique modifié pour relier les TP. Images et paquets à préparer avant la séance. Les TP 10 et 07 sont assistés, non automatiquement validés. Chaque script est consultable dans scripts/ ; les étapes qui les invoquent utilisent exactement cette automatisation. Les exercices manuels complets doivent encore être validés sur la machine cible.

## TP 01 — Essential Commands (10 min cibles)
**Objectif :** Préparer une machine Ubuntu. Créer notre environnement et apprendre les commandes utilisées dans tous les autres chapitres.

**Schéma :** Hôte Ubuntu → Utilisateur junior → Workspace

**Lieu :** Hôte

### 1. Identifier la machine
cat lit le fichier système; uname indique l’architecture; free et df présentent RAM et disque.
```bash
cat /etc/os-release; uname -m; free -h; df -h
```

### 2. Préparer les outils
apt actualise le catalogue et installe les outils.
```bash
sudo apt update
sudo apt install -y curl wget nano vim git htop tree sudo openssh-client
```

### 3. Créer le compte
adduser crée le compte; usermod ajoute au groupe sudo; su ouvre une session.
```bash
sudo adduser junior
sudo usermod -aG sudo junior
su - junior
```

### 4. Organiser et écrire
mkdir crée les dossiers; printf écrit le script; chmod autorise son exécution.
```bash
mkdir -p ~/WORKSPACE/{scripts,logs,backup}
cd ~/WORKSPACE
printf '#!/bin/bash\ndate\n' > scripts/check_time.sh
chmod 750 scripts/check_time.sh
./scripts/check_time.sh
```

### 5. Observer
Identifier les répertoires, permissions, processus et ressources.
```bash
pwd; ls -l; tree; ps aux | head; free -h
```

**Résultat attendu :** Le script affiche la date. Le compte junior existe.

**Transition :** Nous avons maintenant besoin d’accéder à la machine à distance.


---

## TP 02 — Remote Access (15 min cibles)
**Objectif :** Administrer sans écran physique. SSH et SFTP servent au terminal et aux fichiers; Cockpit au navigateur; VNC et RDP à l’écran distant. Les accès graphiques de l’hôte sont facultatifs.

**Schéma :** PC étudiant → SSH / SFTP → Ubuntu + Cockpit

**Lieu :** Hôte et poste étudiant

### 1. Installer les services
systemctl active les services immédiatement et au démarrage.
```bash
sudo apt install -y openssh-server cockpit cockpit-storaged
sudo systemctl enable --now ssh cockpit.socket
```

### 2. Depuis le poste étudiant
Le tunnel transporte Cockpit de manière chiffrée. Ouvrir https://localhost:9090.
```bash
ssh -L 9090:127.0.0.1:9090 utilisateur@IP_HOTE
```

### 3. Transférer un fichier
Dans SFTP, utiliser put et get. Les identifiants sont ceux de SSH.
```bash
sftp utilisateur@IP_HOTE
```

### 4. Bureau optionnel
XFCE, XRDP et TigerVNC; définir un mot de passe local unique. Garder le pare-feu cloud fermé.
```bash
sudo env LAB_DESKTOP=1 bash install.sh --chapter 02
sudo passwd junior
```

### 5. VNC du bureau (session junior)
Définir le mot de passe VNC interactif. Dans un autre terminal du poste: ssh -L 5901:127.0.0.1:5901 utilisateur@IP_HOTE ; connecter VNC à localhost:5901.
```bash
su - junior
printf '#!/bin/sh\nexec dbus-launch --exit-with-session startxfce4\n' > ~/.xstartup
chmod 700 ~/.xstartup
tigervncserver :1 -localhost yes -xstartup ~/.xstartup
```

### 6. RDP (poste étudiant)
Ouvrir mstsc vers localhost:3389, utilisateur junior. FTP/FTPS: voir extension du guide, non indispensable pour le site.
```bash
ssh -L 3389:127.0.0.1:3389 utilisateur@IP_HOTE
```

**Résultat attendu :** SSH/SFTP et Cockpit répondent; VNC/RDP si option bureau testée.

**Transition :** Nous pouvons piloter la virtualisation depuis le navigateur.


---

## TP 05 — KVM / QEMU (20 min cibles)
**Objectif :** Créer un ordinateur virtuel. KVM accélère le CPU, QEMU construit la machine. L’image Ubuntu Cloud évite l’installation ISO manuelle.

**Schéma :** Ubuntu hôte → KVM / QEMU → PC virtuel

**Lieu :** Hôte

### 1. Vérifier le moteur
Si /dev/kvm manque, le TP ne peut pas être validé en accélération matérielle.
```bash
ls -l /dev/kvm
lscpu | grep -E 'Virtualization|Hypervisor'
```

### 2. Installer KVM
Les outils manipulent les disques et démarrent les machines.
```bash
sudo apt install -y qemu-kvm qemu-utils cloud-image-utils cpu-checker
kvm-ok
```

### 3. Préparer l’image et le démarrage
Le script télécharge Ubuntu Cloud, crée pc.qcow2, cloud-init, une clé SSH locale et démarre QEMU avec 2 Gio RAM. Lire le script avant son lancement.
```bash
sudo bash scripts/05.sh
```

### 4. Observer le disque
QCOW2 est un disque virtuel à allocation dynamique.
```bash
sudo qemu-img info --force-share /var/lib/libvirt/images/virtuallab/pc.qcow2
```

### 5. Connexion au PC depuis l’hôte
QEMU redirige le port local 2222 vers SSH du PC. Quitter avec exit.
```bash
sudo ssh -i /var/lib/virtuallab/pc.key -p 2222 lab@127.0.0.1
```

**Résultat attendu :** PC répond en SSH et la console VNC locale 5905 est disponible.

**Transition :** Nous voulons gérer la même VM sans la longue commande QEMU.


---

## TP 06 — Libvirt / Virt-Manager (10 min cibles)
**Objectif :** Gérer les machines et le réseau. Importer le disque existant dans Libvirt sans le recréer; préparer le réseau partagé.

**Schéma :** QEMU manuel → Libvirt + Cockpit → Réseau 10.77.0.0/24

**Lieu :** Hôte

### 1. Installer Libvirt
Libvirt gère le cycle de vie des machines. Virt-Manager et Cockpit donnent une vue graphique.
```bash
sudo apt install -y libvirt-daemon-system libvirt-clients virtinst cockpit-machines virt-manager
```

### 2. Importer et créer le réseau
Le script arrête QEMU proprement, crée vl-net (NAT), réserve les IP et importe le disque via virt-install.
```bash
sudo bash scripts/06.sh
```

### 3. Inspecter
Observer la VM et sa carte réseau.
```bash
sudo virsh list --all
sudo virsh net-list --all
sudo virsh domiflist vl-pc
```

### 4. Se connecter au PC
Adresse privée fixe attribuée par DHCP; la redirection 2222 du TP05 n'est plus nécessaire.
```bash
sudo ssh -i /var/lib/virtuallab/pc.key lab@10.77.0.20
```

**Résultat attendu :** PC est running dans Cockpit; réseau vl-net actif.

**Transition :** Le centre de virtualisation est prêt; organisons le stockage.


---

## TP 03 — Disks & Partitions (15 min cibles)
**Objectif :** Transformer un disque brut en espace utilisable. Créer deux petits disques de démonstration MBR et GPT et deux membres MBR pour le RAID. Ne jamais toucher au disque système.

**Schéma :** Image brute → MBR / GPT → Partition EXT4

**Lieu :** Hôte

### 1. Inventorier
Repérer le disque système et les périphériques loop.
```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
sudo losetup -a
```

### 2. Créer et partitionner les images
truncate crée des fichiers creux; losetup les présente en périphériques bloc; sfdisk crée les partitions; mkfs.ext4 prépare le système de fichiers.
```bash
sudo bash scripts/03.sh
```

### 3. Observer les tables
Les numéros loop varient: ne pas copier un numéro d’un autre étudiant.
```bash
sudo losetup -j /var/lib/virtuallab/mbr.img
sudo losetup -j /var/lib/virtuallab/gpt.img
lsblk -f
```

### 4. Vérifier les montages
Le système de fichiers est accessible via un dossier. Les deux partitions RAID restent non formatées.
```bash
findmnt /mnt/virtuallab-mbr
findmnt /mnt/virtuallab-gpt
cat /mnt/virtuallab-mbr/test.txt
```

**Résultat attendu :** Deux montages EXT4 et deux images RAID prêtes. Les montages de démo ne sont pas persistants.

**Transition :** Nous allons combiner les deux membres RAID pour créer notre stockage.


---

## TP 04 — RAID MDADM (20 min cibles)
**Objectif :** Créer un miroir Linux. Deux membres de 4 Gio reçoivent les mêmes données. Capacité proche de 4 Gio. Redondance simulée sur un seul SSD.

**Schéma :** Disque A + Disque B → MDADM RAID 1 → EXT4 /mnt/virtuallab-raid

**Lieu :** Hôte

### 1. Installer MDADM
mdadm crée et administre le RAID logiciel Linux.
```bash
sudo apt install -y mdadm
```

### 2. Créer le miroir et le montage
Le script identifie les loop par leurs fichiers, crée RAID1 sur leurs partitions, formate le volume agrégé, monte EXT4, crée le fichier HTML et un service de réassemblage au démarrage.
```bash
sudo bash scripts/04.sh
```

### 3. Vérifier
Attendre la fin de synchronisation avant le test de panne.
```bash
cat /proc/mdstat
sudo mdadm --detail /dev/md/virtuallab
findmnt /mnt/virtuallab-raid
```

### 4. Simuler une panne (sur le RAID du lab seulement)
Le fichier reste lisible; réajouter le membre déclenche la reconstruction. Ne pas faire tomber le deuxième membre.
```bash
A=$(sudo losetup -j /var/lib/virtuallab/raid1.img | cut -d: -f1 | head -1)p1
sudo mdadm /dev/md/virtuallab --fail "$A"
cat /mnt/virtuallab-raid/web/index.html
sudo mdadm /dev/md/virtuallab --remove "$A"
sudo mdadm /dev/md/virtuallab --add "$A"
cat /proc/mdstat
```

**Résultat attendu :** RAID1 monté et lisible. Vérifier que [UU] revient après reconstruction.

**Transition :** Il faut rendre le dossier accessible au PC virtuel.


---

## TP 09 — NFS Setup (15 min cibles)
**Objectif :** Consommer le stockage sur une autre machine. Ubuntu hôte devient le premier serveur NFS, PC le client. On reproduira le service avec TrueNAS ensuite.

**Schéma :** RAID / web → NFS 10.77.0.1 → PC /mnt/stockage

**Lieu :** Hôte puis PC

### 1. Installer le serveur
Le serveur exporte un dossier du RAID vers l’adresse privée du PC.
```bash
sudo apt install -y nfs-kernel-server
```

### 2. Configurer l’export et le client
Le script écrit /etc/exports.d/virtuallab.exports avec root_squash et autorise seulement PC. Il installe nfs-common sur PC et configure fstab.
```bash
sudo bash scripts/09.sh
```

### 3. Observer sur hôte
Vérifier le chemin et l’adresse autorisée.
```bash
sudo exportfs -v
```

### 4. Depuis PC
Le dossier apparaît local, mais les données sont sur le RAID de l’hôte.
```bash
findmnt /mnt/stockage
cat /mnt/stockage/index.html
```

**Résultat attendu :** PC lit le fichier HTML distant.

**Transition :** Ce dossier va devenir le contenu d’un site web LXC.


---

## TP 08 — LXC Containers (20 min cibles)
**Objectif :** Créer un conteneur et afficher le site. Le conteneur partage le noyau de PC et Nginx sert les fichiers du partage NFS en lecture seule.

**Schéma :** PC Ubuntu → LXC web / Nginx → Navigateur

**Lieu :** Hôte, PC et poste étudiant

### 1. Sur PC
Installer les conteneurs système et le proxy web.
```bash
sudo apt install -y lxc lxc-utils lxc-templates nginx
```

### 2. Créer/configurer le conteneur depuis l’hôte
lxc-create télécharge Ubuntu minimal, lxc-start démarre, lxc-attach installe Nginx; lxc.mount.entry présente le partage NFS dans /var/www/html. Un proxy sur PC porte le site sur 8080.
```bash
sudo bash scripts/08.sh
```

### 3. Depuis PC
Voir le conteneur et vérifier que la page est issue du partage.
```bash
sudo lxc-ls --fancy
sudo lxc-attach -n web -- cat /var/www/html/index.html
```

### 4. Depuis le poste étudiant
Ouvrir http://localhost:8080.
```bash
ssh -L 8080:10.77.0.20:8080 utilisateur@IP_HOTE
```

### 5. Modifier sur hôte
Actualiser le navigateur. La page change sans reconstruire le conteneur.
```bash
echo '<h1>Le stockage distant fonctionne !</h1>' | sudo tee /mnt/virtuallab-raid/web/index.html
```

**Résultat attendu :** Le site répond via PC → LXC → NFS → RAID.

**Transition :** Comparer le stockage Linux à une appliance NAS.


---

## TP 10 — TrueNAS KVM (20 min cibles)
**Objectif :** Remplacer le serveur de fichiers par TrueNAS. Le serveur spécialisé crée un miroir ZFS, et exporte le même type de partage NFS. Installation via ISO ou image préparée.

**Schéma :** SERVER TrueNAS → ZFS Mirror + NFS → PC / LXC

**Lieu :** Hôte + console + interface TrueNAS

### 1. Préparer l’image
Télécharger une ISO officielle compatible et vérifier le checksum. Le script crée un système de 24 Gio et deux disques de 10 Gio; il ne configure pas automatiquement TrueNAS.
```bash
sudo env TRUENAS_ISO=/chemin/TrueNAS.iso bash install.sh --chapter 10
sudo bash appliance.sh nas
```

### 2. Ouvrir la console
VNC localhost:5910. Installer uniquement sur le disque système, puis éjecter l’ISO via Cockpit et démarrer sur le disque.
```bash
ssh -L 5910:127.0.0.1:5910 utilisateur@IP_HOTE
```

### 3. Interface web du NAS
Ouvrir http://localhost:9080 ou https://localhost:9443. Si redirection, vérifier le port. Storage : pool « pool », deux disques de données en Mirror, dataset « web ». Shares : NFS /mnt/pool/web, autoriser 10.77.0.20, définir ACL/UID 1000 en lecture/écriture. Activer NFS.
```bash
ssh -L 9443:10.77.0.10:443 -L 9080:10.77.0.10:80 utilisateur@IP_HOTE
```

### 4. Depuis PC, préparer la page
Valider lecture/écriture avec l’utilisateur lab. Ne pas activer no_root_squash.
```bash
sudo mkdir -p /mnt/nas-test
sudo mount -t nfs4 10.77.0.10:/mnt/pool/web /mnt/nas-test
cp /mnt/stockage/index.html /mnt/nas-test/index.html
sudo umount /mnt/nas-test
```

### 5. Basculer depuis hôte
Le script arrête LXC, remplace le montage NFS et relance le conteneur. Utiliser storage-switch.sh linux pour revenir au RAID Linux avant d'arrêter TrueNAS.
```bash
sudo bash storage-switch.sh nas
```

**Résultat attendu :** Le même site fonctionne depuis TrueNAS si le pool, les permissions et NFS ont été validés. Configuration manuelle requise.

**Transition :** Dernier chapitre : comparer KVM à Xen, sans dépendance au site.


---

## TP 07 — XE Command Mastery (20 min cibles)
**Objectif :** Découvrir un autre hyperviseur. XCP-ng est une VM de démonstration indépendante. Nécessite la virtualisation imbriquée. Ne pas démarrer en même temps que TrueNAS.

**Schéma :** Ubuntu KVM → XCP-ng Xen → VM interne

**Lieu :** Hôte puis XCP-ng

### 1. Revenir au stockage Linux
Attendre que TrueNAS soit arrêté. Le site continue d’utiliser le RAID Linux.
```bash
sudo bash storage-switch.sh linux
sudo virsh shutdown vl-server
```

### 2. Préparer XCP-ng
ISO officielle ou XCP_IMAGE déjà installée. 8 Gio RAM, disque système 70 Gio. Extensions CPU requises.
```bash
sudo env XCP_ISO=/chemin/xcp-ng.iso bash install.sh --chapter 07
sudo bash appliance.sh xen
```

### 3. Console
VNC localhost:5911. Installer XCP-ng sur le disque dédié, éjecter ISO via Cockpit et démarrer sur disque.
```bash
ssh -L 5911:127.0.0.1:5911 utilisateur@IP_HOTE
```

### 4. Connexion et commandes XE (depuis hôte)
Saisir le mot de passe défini lors de l’installation. Dans XCP-ng exécuter les commandes suivantes.
```bash
ssh root@10.77.0.30
```

### 5. Dans XCP-ng
XAPI gère les ressources Xen. Créer une VM à partir d'un template via xe vm-install template=<UUID> new-name-label=demo puis xe vm-start uuid=<UUID> après configuration du disque/OS. Ne pas formater les partitions système.
```bash
xe host-list
xe vm-list
xe network-list
xe sr-list
xe template-list
```

**Résultat attendu :** Le host Xen répond à xe. La VM interne et le démarrage sont à vérifier sur matériel compatible.

**Transition :** Le site final reste indépendant de Xen.


## Extension FTP/FTPS
Optionnel sur un réseau isolé: ne pas exposer FTP en clair sur Internet. Sur Ubuntu de test, installer vsftpd, conserver une copie de /etc/vsftpd.conf, activer local_enable et write_enable, désactiver anonymous_enable, limiter listen_address à 127.0.0.1, configurer TLS et un certificat local avec force_local_logins_ssl et force_local_data_ssl. Utiliser un tunnel SSH pour 21 (port local 2121) et les ports passifs configurés, par exemple 40000–40002. Cette extension n'est pas automatisée dans cette version; SFTP est le transfert utilisé dans le parcours principal.

## Sources officielles
- Ubuntu Cloud: https://cloud-images.ubuntu.com/noble/current/
- TrueNAS: https://www.truenas.com/download-truenas-scale/
- XCP-ng: https://docs.xcp-ng.org/guides/xcpng-in-a-vm/
- Cockpit: https://cockpit-project.org/

## Recette
Exécuter check.sh puis tester SSH, RDP/VNC si activés, [UU] du RAID après reconstruction, redémarrage de l'hôte, montage NFS, HTTP via LXC, lecture/écriture TrueNAS, commandes xe. Les tests de VM interne Xen et du NAS sont manuels. Ne jamais lancer sur une machine de production.
