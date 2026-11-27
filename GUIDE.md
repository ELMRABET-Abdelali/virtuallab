# VirtualLab — parcours léger 8 Go
Ubuntu 24.04 x86-64. KVM si disponible, QEMU TCG sinon. Aucun Docker, Kubernetes, TrueNAS ou Xen obligatoire. Objectif 3 h non testé.

## TP 01 — Essential Commands

Préparer une machine Ubuntu. Créer notre environnement et apprendre les commandes utilisées dans tous les autres chapitres.

Schéma : Hôte Ubuntu → Utilisateur junior → Workspace

Lieu : Hôte

### Identifier la machine
cat lit le fichier système; uname indique l’architecture; free et df présentent RAM et disque.
```bash
cat /etc/os-release; uname -m; free -h; df -h
```

### Préparer les outils
apt actualise le catalogue et installe les outils.
```bash
sudo apt update
sudo apt install -y curl wget nano vim git htop tree sudo openssh-client
```

### Créer le compte
adduser crée le compte; usermod ajoute au groupe sudo; su ouvre une session.
```bash
sudo adduser junior
sudo usermod -aG sudo junior
su - junior
```

### Organiser et écrire
mkdir crée les dossiers; printf écrit le script; chmod autorise son exécution.
```bash
mkdir -p ~/WORKSPACE/{scripts,logs,backup}
cd ~/WORKSPACE
printf '#!/bin/bash\ndate\n' > scripts/check_time.sh
chmod 750 scripts/check_time.sh
./scripts/check_time.sh
```

### Observer
Identifier les répertoires, permissions, processus et ressources.
```bash
pwd; ls -l; tree; ps aux | head; free -h
```

Résultat attendu : Le script affiche la date. Le compte junior existe.

Transition : Nous avons maintenant besoin d’accéder à la machine à distance.

## TP 02 — Remote Access

Administrer sans écran physique. SSH et SFTP servent au terminal et aux fichiers; Cockpit au navigateur; VNC et RDP à l’écran distant. Les accès graphiques de l’hôte sont facultatifs.

Schéma : PC étudiant → SSH / SFTP → Ubuntu + Cockpit

Lieu : Hôte et poste étudiant

### Installer les services
systemctl active les services immédiatement et au démarrage.
```bash
sudo apt install -y openssh-server cockpit cockpit-storaged
sudo systemctl enable --now ssh cockpit.socket
```

### Depuis le poste étudiant
Le tunnel transporte Cockpit de manière chiffrée. Ouvrir https://localhost:9090.
```bash
ssh -L 9090:127.0.0.1:9090 utilisateur@IP_HOTE
```

### Transférer un fichier
Dans SFTP, utiliser put et get. Les identifiants sont ceux de SSH.
```bash
sftp utilisateur@IP_HOTE
```

### Bureau optionnel
XFCE, XRDP et TigerVNC; définir un mot de passe local unique. Garder le pare-feu cloud fermé.
```bash
sudo env LAB_DESKTOP=1 bash install.sh --chapter 02
sudo passwd junior
```

### VNC du bureau (session junior)
Définir le mot de passe VNC interactif. Dans un autre terminal du poste: ssh -L 5901:127.0.0.1:5901 utilisateur@IP_HOTE ; connecter VNC à localhost:5901.
```bash
su - junior
printf '#!/bin/sh\nexec dbus-launch --exit-with-session startxfce4\n' > ~/.xstartup
chmod 700 ~/.xstartup
tigervncserver :1 -localhost yes -xstartup ~/.xstartup
```

### RDP (poste étudiant)
Ouvrir mstsc vers localhost:3389, utilisateur junior. FTP/FTPS: voir extension du guide, non indispensable pour le site.
```bash
ssh -L 3389:127.0.0.1:3389 utilisateur@IP_HOTE
```

Résultat attendu : SSH/SFTP et Cockpit répondent; VNC/RDP si option bureau testée.

Transition : Nous pouvons piloter la virtualisation depuis le navigateur.

## TP 05 — KVM / QEMU

Créer un ordinateur virtuel. QEMU construit la machine. KVM accélère si /dev/kvm est disponible ; sinon QEMU TCG émule le processeur. Ubuntu Cloud évite une installation ISO.

Schéma : Ubuntu hôte → QEMU : KVM ou TCG → PC virtuel

Lieu : Hôte

### Identifier le moteur
Si /dev/kvm manque, le script choisit TCG. C'est une véritable VM émulée, pas une validation de KVM.
```bash
ls -l /dev/kvm
lscpu
```

### Installer QEMU
QEMU émule le PC, qemu-img prépare le disque, cloud-init configure SSH.
```bash
sudo apt install -y qemu-system-x86 qemu-utils cloud-image-utils cpu-checker
```

### Préparer l’image et le démarrage
Le script prépare Ubuntu Cloud, QCOW2 et la clé SSH locale. Il démarre la VM avec KVM ou TCG et 1,5 Gio RAM.
```bash
sudo bash scripts/05.sh
```

### Observer le disque
QCOW2 est un disque virtuel à allocation dynamique.
```bash
sudo qemu-img info --force-share /var/lib/libvirt/images/virtuallab/pc.qcow2
```

### Connexion au PC depuis l’hôte
QEMU redirige le port local 2222 vers SSH du PC. Quitter avec exit.
```bash
sudo ssh -i /var/lib/virtuallab/pc.key -p 2222 lab@127.0.0.1
```

Résultat attendu : PC répond en SSH et la console VNC locale 5905 est disponible.

Transition : Nous voulons gérer la même VM sans la longue commande QEMU.

## TP 06 — Libvirt / Virt-Manager

Gérer les machines et le réseau. Importer le disque existant dans Libvirt sans le recréer; préparer le réseau partagé. Le même moteur KVM ou TCG est conservé.

Schéma : QEMU manuel → Libvirt + Cockpit → Réseau 10.77.0.0/24

Lieu : Hôte

### Installer Libvirt
Libvirt gère le cycle de vie des machines. Virt-Manager et Cockpit donnent une vue graphique.
```bash
sudo apt install -y libvirt-daemon-system libvirt-clients virtinst cockpit-machines virt-manager
```

### Importer et créer le réseau
Le script arrête QEMU proprement, crée vl-net (NAT), réserve les IP et importe le disque via virt-install.
```bash
sudo bash scripts/06.sh
```

### Inspecter
Observer la VM et sa carte réseau.
```bash
sudo virsh list --all
sudo virsh net-list --all
sudo virsh domiflist vl-pc
```

### Se connecter au PC
Adresse privée fixe attribuée par DHCP; la redirection 2222 du TP05 n'est plus nécessaire.
```bash
sudo ssh -i /var/lib/virtuallab/pc.key lab@10.77.0.20
```

### Vérifier le moteur
type='kvm' indique l'accélération matérielle ; type='qemu' l'émulation logicielle.
```bash
sudo virsh dumpxml vl-pc | head -n 1
```

Résultat attendu : PC est running dans Cockpit; réseau vl-net actif.

Transition : Le réseau est prêt. Apprenons à ajouter un disque à la VM.

## TP 07 — virsh — ressources et cycle de vie

Administrer la VM sans second hyperviseur. Inventaire, ressources, cycle de vie et stockage : concepts communs à virsh et XE. XCP-ng et XE restent des notions comparatives non exécutées.

Schéma : PC Ubuntu → Disque QCOW2 ajouté à chaud → Libvirt

Lieu : Hôte puis PC

### Inventorier
CPU, mémoire, disques, interfaces réseau.
```bash
sudo virsh dominfo vl-pc
sudo virsh domblklist vl-pc
sudo virsh domiflist vl-pc
```

### Ajouter un disque
qemu-img crée un disque de 256 Mio, virsh attach-disk l'ajoute à chaud et à la définition persistante.
```bash
sudo bash scripts/07.sh
```

### Depuis PC
Identifier le disque VL_PRACTICE. Ne pas formater le disque système.
```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,SERIAL
```

### Comparer
Sous Xen, les équivalents conceptuels sont xe vm-list et xe network-list. Nous ne lançons pas Xen.
```bash
sudo virsh list --all
sudo virsh net-list --all
```

Résultat attendu : Le disque d’exercice est visible dans PC et Libvirt.

Transition : Préparer le stockage partagé de l'hôte.

## TP 03 — Disks & Partitions

Transformer un disque brut en espace utilisable. Créer deux petits disques de démonstration MBR et GPT et deux membres MBR pour le RAID. Ne jamais toucher au disque système.

Schéma : Image brute → MBR / GPT → Partition EXT4

Lieu : Hôte

### Inventorier
Repérer le disque système et les périphériques loop.
```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
sudo losetup -a
```

### Créer et partitionner les images
truncate crée des fichiers creux; losetup les présente en périphériques bloc; sfdisk crée les partitions; mkfs.ext4 prépare le système de fichiers.
```bash
sudo bash scripts/03.sh
```

### Observer les tables
Les numéros loop varient: ne pas copier un numéro d’un autre étudiant.
```bash
sudo losetup -j /var/lib/virtuallab/mbr.img
sudo losetup -j /var/lib/virtuallab/gpt.img
lsblk -f
```

### Vérifier les montages
Le système de fichiers est accessible via un dossier. Les deux partitions RAID restent non formatées.
```bash
findmnt /mnt/virtuallab-mbr
findmnt /mnt/virtuallab-gpt
cat /mnt/virtuallab-mbr/test.txt
```

Résultat attendu : Deux montages EXT4 et deux images RAID prêtes. Les montages de démo ne sont pas persistants.

Transition : Nous allons combiner les deux membres RAID pour créer notre stockage.

## TP 04 — RAID MDADM

Créer un miroir Linux. Deux membres de 4 Gio reçoivent les mêmes données. Capacité proche de 4 Gio. Redondance simulée sur un seul SSD.

Schéma : Disque A + Disque B → MDADM RAID 1 → EXT4 /mnt/virtuallab-raid

Lieu : Hôte

### Installer MDADM
mdadm crée et administre le RAID logiciel Linux.
```bash
sudo apt install -y mdadm
```

### Créer le miroir et le montage
Le script identifie les loop par leurs fichiers, crée RAID1 sur leurs partitions, formate le volume agrégé, monte EXT4, crée le fichier HTML et un service de réassemblage au démarrage.
```bash
sudo bash scripts/04.sh
```

### Vérifier
Attendre la fin de synchronisation avant le test de panne.
```bash
cat /proc/mdstat
sudo mdadm --detail /dev/md/virtuallab
findmnt /mnt/virtuallab-raid
```

### Simuler une panne (sur le RAID du lab seulement)
Le fichier reste lisible; réajouter le membre déclenche la reconstruction. Ne pas faire tomber le deuxième membre.
```bash
A=$(sudo losetup -j /var/lib/virtuallab/raid1.img | cut -d: -f1 | head -1)p1
sudo mdadm /dev/md/virtuallab --fail "$A"
cat /mnt/virtuallab-raid/web/index.html
sudo mdadm /dev/md/virtuallab --remove "$A"
sudo mdadm /dev/md/virtuallab --add "$A"
cat /proc/mdstat
```

Résultat attendu : RAID1 monté et lisible. Vérifier que [UU] revient après reconstruction.

Transition : Il faut rendre le dossier accessible au PC virtuel.

## TP 09 — NFS Setup

Consommer le stockage sur une autre machine. Ubuntu hôte devient SERVER NFS, PC le client. Le RAID construit précédemment héberge les fichiers.

Schéma : RAID / web → NFS 10.77.0.1 → PC /mnt/stockage

Lieu : Hôte puis PC

### Installer le serveur
Le serveur exporte un dossier du RAID vers l’adresse privée du PC.
```bash
sudo apt install -y nfs-kernel-server
```

### Configurer l’export et le client
Le script écrit /etc/exports.d/virtuallab.exports avec root_squash et autorise seulement PC. Il installe nfs-common sur PC et configure fstab.
```bash
sudo bash scripts/09.sh
```

### Observer sur hôte
Vérifier le chemin et l’adresse autorisée.
```bash
sudo exportfs -v
```

### Depuis PC
Le dossier apparaît local, mais les données sont sur le RAID de l’hôte.
```bash
findmnt /mnt/stockage
cat /mnt/stockage/index.html
```

Résultat attendu : PC lit le fichier HTML distant.

Transition : Ce dossier va devenir le contenu d’un site web LXC.

## TP 08 — LXC Containers

Créer un conteneur et afficher le site. Le conteneur partage le noyau de PC et Nginx sert les fichiers du partage NFS en lecture seule.

Schéma : PC Ubuntu → LXC web / Nginx → Navigateur

Lieu : Hôte, PC et poste étudiant

### Sur PC
Installer les conteneurs système et le proxy web.
```bash
sudo apt install -y lxc lxc-utils lxc-templates nginx
```

### Créer/configurer le conteneur depuis l’hôte
lxc-create télécharge Ubuntu minimal, lxc-start démarre, lxc-attach installe Nginx; lxc.mount.entry présente le partage NFS dans /var/www/html. Un proxy sur PC porte le site sur 8080.
```bash
sudo bash scripts/08.sh
```

### Depuis PC
Voir le conteneur et vérifier que la page est issue du partage.
```bash
sudo lxc-ls --fancy
sudo lxc-attach -n web -- cat /var/www/html/index.html
```

### Depuis le poste étudiant
Ouvrir http://localhost:8080.
```bash
ssh -L 8080:10.77.0.20:8080 utilisateur@IP_HOTE
```

### Modifier sur hôte
Actualiser le navigateur. La page change sans reconstruire le conteneur.
```bash
echo '<h1>Le stockage distant fonctionne !</h1>' | sudo tee /mnt/virtuallab-raid/web/index.html
```

Résultat attendu : Le site répond via PC → LXC → NFS → RAID.

Transition : Le site est en ligne. Vérifions maintenant la sauvegarde et toute la chaîne.

## TP 10 — NAS léger — sauvegarde et recette

Prouver que toute l’infrastructure fonctionne. Ubuntu joue le rôle de NAS grâce à RAID et NFS. Cockpit visualise le stockage, sans TrueNAS. Nous réalisons une sauvegarde et une restauration de test.

Schéma : RAID / NFS → LXC et HTTP → Sauvegarde vérifiée

Lieu : Hôte, PC et navigateur

### Observer le stockage
Vérifier RAID, système de fichiers et clients autorisés.
```bash
sudo mdadm --detail /dev/md/virtuallab
findmnt /mnt/virtuallab-raid
sudo exportfs -v
```

### Sauvegarder et restaurer
tar sauvegarde le dossier web, sha256sum contrôle l'archive, cmp compare la restauration dans un dossier temporaire. La sauvegarde locale doit être copiée ailleurs pour une protection réelle.
```bash
sudo bash scripts/10.sh
```

### Vérifier toute la chaîne
Le fichier lu sur NFS est comparé à la page HTTP servie.
```bash
sudo bash check.sh
```

### Modifier la page
Le site change sans recréer le conteneur.
```bash
echo '<h1>VirtualLab : stockage distant opérationnel</h1>' | sudo tee /mnt/virtuallab-raid/web/index.html
curl -fsS http://10.77.0.20:8080/
```

Résultat attendu : Le fichier RAID, le montage NFS, le conteneur et la réponse HTTP correspondent. Sauvegarde vérifiée.

Transition : Le projet est terminé. Copier la sauvegarde hors du serveur.

Extensions : anciens scripts TrueNAS/XCP-ng dans scripts/advanced/, non testés. FTPS reste manuel, SFTP privilégié.
