#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
[[ $EUID == 0 ]] || { echo 'Utiliser sudo bash teach.sh'; exit 1; }
mode=guided
if [[ ${1:-} == --auto || ${1:-} == --step ]]; then mode=${1#--}; shift; fi
chapter=${1:-all}
selected=${2:-}
order="01 02 05 06 07 03 04 09 08 10"
[[ $chapter == all || " $order " == *" $chapter "* ]] || exit 2
if [[ $mode == step && ! $selected =~ ^[0-9]{2}$ ]]; then exit 2; fi
if [[ $mode == guided && ! -t 0 ]]; then echo "Utiliser --auto en non interactif"; exit 2; fi
run(){ local n=$1 s=$2 title=$3 why=$4 expected=$5 extra=$6
 [[ $chapter == all || $chapter == "$n" ]] || return 0
 [[ $mode != step || $selected == "$s" ]] || return 0
 printf '\n=== TP %s · étape %s : %s ===\nPourquoi : %s\n' "$n" "$s" "$title" "$why"
 cat "steps/$n/$s.sh"
 if [[ $mode == guided ]]; then read -r -p 'Entrée pour exécuter (Ctrl+C pour arrêter) : ' _; fi
 bash "steps/$n/$s.sh"
 printf '\nAttendu : %s\n' "$expected"
 [[ -z $extra ]] || printf 'Manipulation personnelle (non automatisée) : %s\n' "$extra"
 if [[ $mode == guided ]]; then read -r -p 'Vérifier le résultat puis Entrée pour continuer : ' _; fi
}
run '01' '01' 'Identifier et préparer Ubuntu' 'apt update actualise le catalogue ; apt install installe les outils de travail.' 'Ubuntu 24.04, RAM et espace disque visibles.' ''
run '01' '02' 'Créer le compte junior' 'Un compte personnel évite le travail quotidien en root. Le groupe sudo permet l'\''administration.' 'Compte junior, groupe sudo, dossier /home/junior.' 'Sur SERVER : sudo passwd junior ; choisir un mot de passe personnel (pas de mot de passe commun). Puis su - junior, whoami, pwd, exit. Ce mot de passe sert à sudo/Cockpit, pas forcément à SSH.'
run '01' '03' 'Créer l'\''espace de travail' 'scripts = programmes, logs = journaux, backup = archives. install -d crée les dossiers avec le bon propriétaire.' 'Trois dossiers appartenant à junior.' ''
run '01' '04' 'Créer et exécuter un script' 'printf écrit un fichier ; chown attribue son propriétaire ; chmod 750 autorise l'\''exécution ; runuser agit en tant que junior.' 'Heure système : puis date ; droits -rwxr-x---.' 'En junior : cd ~/WORKSPACE ; nano scripts/check_time.sh ; écrire #!/bin/bash et date sur deux lignes ; enregistrer ; chmod 750 scripts/check_time.sh ; ./scripts/check_time.sh.'
run '01' '05' 'Journal et sauvegarde' 'grep sélectionne les lignes d'\''erreur ; tar rassemble les scripts en archive.' 'ERROR exemple ; scripts/check_time.sh.' ''
run '02' '01' 'Installer SSH et Cockpit' 'SSH chiffre la connexion ; SFTP transfère les fichiers ; Cockpit donne une interface graphique web.' 'active ; active ; service cockpit.' 'MobaXterm > Session > SSH : IP publique de SERVER, compte initial autorisé. Garder cette session ouverte.'
run '02' '02' 'Préparer la connexion par clé' 'La clé publique est autorisée sur SERVER ; la clé privée reste dans MobaXterm. Le mot de passe local n'\''est pas la clé.' 'Dossier 700, fichier 600, propriétaire junior.' 'MobaXterm > Tools > MobaKeyGen : générer une clé Ed25519 ou RSA, enregistrer la clé privée avec phrase secrète, copier la clé publique OpenSSH. Dans SERVER : sudo -u junior nano /home/junior/.ssh/authorized_keys ; coller la ligne publique entière. Nouvelle session SSH : username junior, Advanced SSH settings > Use private key. Tester whoami. Ne pas désactiver l'\''accès initial.'
run '02' '03' 'Transférer un fichier avec SFTP' 'SFTP utilise la même connexion SSH. Créons un fichier à télécharger et à renvoyer.' 'Bonjour VirtualLab.' 'Dans MobaXterm, panneau SFTP : ouvrir WORKSPACE, télécharger bonjour.txt, modifier sur Windows, renvoyer sous bonjour-retour.txt. En SSH : cat ~/WORKSPACE/bonjour-retour.txt. Pour Cockpit : Tunneling local 9090 vers 127.0.0.1:9090 sur SERVER ; https://localhost:9090 ; compte junior et mot de passe local.'
run '02' '04' 'Bureau distant VNC/RDP (option)' 'XFCE fournit le bureau, TigerVNC et XRDP permettent d'\''y accéder. On garde ces ports locaux.' 'active si LAB_DESKTOP=1 ; sinon option ignorée.' 'Activer : sudo env LAB_DESKTOP=1 bash teach.sh --step 02 04. Puis sudo passwd junior. En junior (su - junior) : nano ~/.xstartup, écrire #!/bin/sh et exec dbus-launch --exit-with-session startxfce4 ; chmod 700 ~/.xstartup ; tigervncserver :1 -localhost yes -xstartup ~/.xstartup. Définir le mot de passe VNC. MobaXterm > Tunneling local 5901 vers 127.0.0.1:5901 sur SERVER ; session VNC localhost:5901. RDP : tunnel 3389 vers 127.0.0.1:3389, session RDP localhost:3389. Ne pas ouvrir les ports publiquement.'
run '05' '01' 'Installer QEMU et identifier KVM' 'QEMU construit la VM ; KVM accélère si le processeur le permet ; sinon TCG émule les instructions.' 'Version de QEMU ; moteur kvm ou qemu (TCG).' ''
run '05' '02' 'Télécharger Ubuntu et préparer son disque' 'L'\''image Cloud contient déjà Ubuntu. QCOW2 est un disque virtuel extensible ; on fixe sa capacité à 12 Gio.' 'format qcow2 ; virtual size 12 GiB.' ''
run '05' '03' 'Configurer l'\''identité de PC' 'cloud-init prépare le compte lab, sa clé SSH, son nom et son réseau. Le seed ISO contient la configuration, pas le système.' 'seed.iso ; hostname pc ; compte lab.' ''
run '05' '04' 'Démarrer PC' 'QEMU alloue 1,5 Gio de RAM et 2 vCPU, connecte le disque et ouvre deux ports locaux : SSH 2222 et VNC 5905.' 'Console VNC en écoute locale.' 'MobaXterm > Tunneling : local 5905 vers 127.0.0.1:5905 sur SERVER. Session VNC localhost:5905. Observer le démarrage de PC.'
run '05' '05' 'Vérifier la connexion à PC' 'SSH traverse la redirection 2222. hostname et whoami prouvent qu'\''on est dans l'\''invité.' 'pc ; lab ; environ 1,5 Gio de RAM.' 'Depuis SERVER : sudo ssh -i /var/lib/virtuallab/pc.key -p 2222 lab@127.0.0.1 ; dans PC : sudo passwd lab (mot de passe local personnel), exit. Tester lab dans la console VNC. SSH par mot de passe reste désactivé.'
run '06' '01' 'Installer Libvirt et l'\''interface Machines' 'Libvirt orchestre QEMU ; virsh est le client terminal ; cockpit-machines l'\''interface web.' 'active ; liste des VM.' ''
run '06' '02' 'Arrêter QEMU sans perdre le disque' 'On arrête l'\''invité avant d'\''importer son disque ; jamais deux hyperviseurs sur le même disque.' 'Le disque reste présent après arrêt.' ''
run '06' '03' 'Créer le réseau privé' 'NAT permet l'\''accès Internet depuis PC. DHCP réserve l'\''adresse 10.77.0.20 ; SERVER est 10.77.0.1.' 'vl-net active ; 10.77.0.1/24.' ''
run '06' '04' 'Importer et démarrer PC' 'virt-install --import réutilise le disque existant et définit la machine avec son réseau. On ne réinstalle pas Ubuntu.' 'vl-pc running ; type kvm ou qemu.' 'Cockpit > Machines virtuelles > vl-pc : observer mémoire, CPU, disques, état et console.'
run '06' '05' 'Entrer dans PC et gérer son cycle de vie' 'Après import, SSH passe par l'\''adresse privée. virsh dominfo et domiflist montrent les ressources et le réseau.' 'pc ; lab ; 10.77.0.20.' 'Sur SERVER : sudo ssh -i /var/lib/virtuallab/pc.key lab@10.77.0.20 ; exit. Tester sudo virsh shutdown vl-pc ; sudo virsh domstate vl-pc ; attendre shut off puis sudo virsh start vl-pc. Ne pas supprimer la VM nécessaire au projet. virsh undefine retire une définition : notion seulement.'
run '07' '01' 'Créer un disque virtuel supplémentaire' 'qemu-img create crée un petit disque de démonstration pour PC.' 'QCOW2 256 Mio.' ''
run '07' '02' 'Ajouter le disque et observer' 'virsh attach-disk ajoute le disque à chaud et à la définition persistante. vdb ne doit pas être occupé.' 'vdb 256 Mio, VL_PRACTICE ; vda reste le disque système.' 'Cockpit > PC > Disques. Ce disque illustre la virtualisation. Les deux disques RAID seront créés sur SERVER, pas sur PC. XE est remplacé par virsh.'
run '03' '01' 'Identifier les disques de SERVER' 'lsblk montre les disques et partitions. MBR/GPT sont des tables de partitions, EXT4 un système de fichiers.' 'Repérer le disque système ; ne jamais le formater.' ''
run '03' '02' 'Créer les disques MBR et GPT' 'truncate crée des images ; loop les expose en périphériques ; sfdisk partitionne ; mkfs.ext4 formate ; mount rend accessible.' 'Deux montages ext4 ; Partition mbr et Partition gpt.' 'Dans Cockpit > Stockage, observer les périphériques. Les numéros loop changent selon l'\''hôte.'
run '03' '03' 'Préparer les deux membres RAID' 'Deux fichiers de 4 Gio, chacun avec une partition MBR de type RAID. Pas de formatage des membres individuels.' 'Deux périphériques loop distincts, une partition chacun.' ''
run '04' '01' 'Assembler le RAID 1' 'mdadm combine les deux partitions en miroir ; mkfs.ext4 formate le volume logique. La capacité est proche d'\''un seul membre.' 'raid1 ; 2 membres ; [UU] après synchronisation.' ''
run '04' '02' 'Monter le volume et préparer sa persistance' 'Le service systemd réattache les images et assemble le RAID par UUID au démarrage. Le dossier servira au NFS.' 'Montage ext4 ; service active.' ''
run '04' '03' 'Écrire le futur site sur le RAID' 'On crée index.html sur le RAID ; il sera lu ensuite par PC et LXC.' 'Le fichier HTML existe ; les deux disques actifs après synchro.' 'RAID pédagogique sur un SSD unique. Démonstration panne : attendre [UU], identifier le membre par losetup -j /var/lib/virtuallab/raid1.img, puis suivre l'\''ancien guide RAID avant de réintégrer ce membre. Ne jamais faire tomber les deux.'
run '09' '01' 'Installer le serveur NFS' 'NFS partage le dossier RAID sur le réseau. Seul PC 10.77.0.20 est autorisé ; root_squash limite le root distant.' 'Export /mnt/virtuallab-raid/web pour 10.77.0.20 ; active.' ''
run '09' '02' 'Installer le client NFS dans PC' 'La fonction pc exécute une commande SSH dans la VM. nfs-common fournit les outils de montage.' 'Status: install ok installed.' ''
run '09' '03' 'Monter et lire le partage' 'fstab enregistre le montage réseau. PC lit le fichier de SERVER comme un fichier local.' 'Source 10.77.0.1:/mnt/virtuallab-raid/web ; nfs4 ; HTML.' 'Depuis SERVER, écrire un fichier dans /mnt/virtuallab-raid/web ; depuis PC, le lire dans /mnt/stockage. C'\''est le premier résultat réseau concret.'
run '08' '01' 'Installer LXC et créer web' 'LXC partage le noyau de PC. lxc-create télécharge un système Ubuntu minimal.' 'Conteneur web créé.' ''
run '08' '02' 'Démarrer et installer Nginx' 'lxc-start démarre le conteneur, lxc-attach exécute des commandes dedans. Nginx sert les fichiers HTTP.' 'web RUNNING ; nginx active.' ''
run '08' '03' 'Donner le stockage distant au conteneur' 'On arrête web, lie /mnt/stockage à /var/www/html en lecture seule, puis redémarre. Le fichier n'\''est pas copié.' 'Le HTML du RAID apparaît dans LXC.' ''
run '08' '04' 'Rendre le site accessible' 'Le proxy Nginx de PC expose le conteneur sur 8080 ; un service prépare son redémarrage. Le tunnel SSH évite d'\''ouvrir un port public.' 'HTML VirtualLab opérationnel.' 'MobaXterm > Tunneling : port local 8080 vers 10.77.0.20:8080, via SERVER. Ouvrir http://localhost:8080. Modifier index.html sur SERVER, recharger le navigateur.'
run '10' '01' 'Sauvegarder et prouver la chaîne complète' 'tar crée une archive, sha256sum vérifie l'\''intégrité, cmp compare la restauration et le contenu HTTP. Rien n'\''est écrasé.' 'Sauvegarde vérifiée ; fichier RAID = HTTP ; quatre sommes identiques.' 'Copier l'\''archive sur un autre support pour une vraie sauvegarde. Vérifier le cours après redémarrage séparément.'
