# Parcours étudiant — pas à pas
Sur un Ubuntu neuf. Depuis le dépôt, `sudo bash teach.sh 01` (pause avant/après chaque étape), `sudo bash teach.sh --step 01 02` (étape unique), `sudo bash install.sh` (automatique, mêmes scripts). Chaque bloc manuel s'exécute dans une session SERVER root depuis le dépôt. Les étapes personnelles ne sont pas automatiques.

## TP 01

### 01. Identifier et préparer Ubuntu
apt update actualise le catalogue ; apt install installe les outils de travail.

```bash
apt-get update
apt-get install -y curl wget nano vim git htop tree sudo openssh-client

cat /etc/os-release | grep PRETTY_NAME
free -h
df -h /
```
Attendu : Ubuntu 24.04, RAM et espace disque visibles.



### 02. Créer le compte junior
Un compte personnel évite le travail quotidien en root. Le groupe sudo permet l'administration.

```bash
id junior >/dev/null 2>&1 || adduser --disabled-password --gecos '' junior
usermod -aG sudo junior

id junior
getent passwd junior
```
Attendu : Compte junior, groupe sudo, dossier /home/junior.

Sur SERVER : sudo passwd junior ; choisir un mot de passe personnel (pas de mot de passe commun). Puis su - junior, whoami, pwd, exit. Ce mot de passe sert à sudo/Cockpit, pas forcément à SSH.

### 03. Créer l'espace de travail
scripts = programmes, logs = journaux, backup = archives. install -d crée les dossiers avec le bon propriétaire.

```bash
install -d -o junior -g junior -m 755 /home/junior/WORKSPACE
install -d -o junior -g junior /home/junior/WORKSPACE/{scripts,logs,backup}

ls -ld /home/junior/WORKSPACE/*
```
Attendu : Trois dossiers appartenant à junior.



### 04. Créer et exécuter un script
printf écrit un fichier ; chown attribue son propriétaire ; chmod 750 autorise l'exécution ; runuser agit en tant que junior.

```bash
printf '#!/bin/bash\necho "Heure système :"\ndate\n' > /home/junior/WORKSPACE/scripts/check_time.sh
chown junior:junior /home/junior/WORKSPACE/scripts/check_time.sh
chmod 750 /home/junior/WORKSPACE/scripts/check_time.sh
runuser -u junior -- /home/junior/WORKSPACE/scripts/check_time.sh

cat /home/junior/WORKSPACE/scripts/check_time.sh
ls -l /home/junior/WORKSPACE/scripts/check_time.sh
```
Attendu : Heure système : puis date ; droits -rwxr-x---.

En junior : cd ~/WORKSPACE ; nano scripts/check_time.sh ; écrire #!/bin/bash et date sur deux lignes ; enregistrer ; chmod 750 scripts/check_time.sh ; ./scripts/check_time.sh.

### 05. Journal et sauvegarde
grep sélectionne les lignes d'erreur ; tar rassemble les scripts en archive.

```bash
runuser -u junior -- bash -c 'printf "INFO démarrage\nERROR exemple\nINFO fin\n" > ~/WORKSPACE/logs/app.log'
runuser -u junior -- bash -c 'tar -czf ~/WORKSPACE/backup/scripts.tar.gz -C ~/WORKSPACE scripts'

grep ERROR /home/junior/WORKSPACE/logs/app.log
tar -tzf /home/junior/WORKSPACE/backup/scripts.tar.gz
```
Attendu : ERROR exemple ; scripts/check_time.sh.



## TP 02

### 01. Installer SSH et Cockpit
SSH chiffre la connexion ; SFTP transfère les fichiers ; Cockpit donne une interface graphique web.

```bash
apt-get install -y openssh-server cockpit cockpit-storaged
systemctl enable --now ssh cockpit.socket

systemctl is-active ssh cockpit.socket
curl -ksSf https://127.0.0.1:9090/ping
```
Attendu : active ; active ; service cockpit.

MobaXterm > Session > SSH : IP publique de SERVER, compte initial autorisé. Garder cette session ouverte.

### 02. Préparer la connexion par clé
La clé publique est autorisée sur SERVER ; la clé privée reste dans MobaXterm. Le mot de passe local n'est pas la clé.

```bash
install -d -m 700 -o junior -g junior /home/junior/.ssh
touch /home/junior/.ssh/authorized_keys
chown junior:junior /home/junior/.ssh/authorized_keys
chmod 600 /home/junior/.ssh/authorized_keys

ls -ld /home/junior/.ssh
ls -l /home/junior/.ssh/authorized_keys
```
Attendu : Dossier 700, fichier 600, propriétaire junior.

MobaXterm > Tools > MobaKeyGen : générer une clé Ed25519 ou RSA, enregistrer la clé privée avec phrase secrète, copier la clé publique OpenSSH. Dans SERVER : sudo -u junior nano /home/junior/.ssh/authorized_keys ; coller la ligne publique entière. Nouvelle session SSH : username junior, Advanced SSH settings > Use private key. Tester whoami. Ne pas désactiver l'accès initial.

### 03. Transférer un fichier avec SFTP
SFTP utilise la même connexion SSH. Créons un fichier à télécharger et à renvoyer.

```bash
runuser -u junior -- bash -c 'echo "Bonjour VirtualLab" > ~/WORKSPACE/bonjour.txt'

cat /home/junior/WORKSPACE/bonjour.txt
```
Attendu : Bonjour VirtualLab.

Dans MobaXterm, panneau SFTP : ouvrir WORKSPACE, télécharger bonjour.txt, modifier sur Windows, renvoyer sous bonjour-retour.txt. En SSH : cat ~/WORKSPACE/bonjour-retour.txt. Pour Cockpit : Tunneling local 9090 vers 127.0.0.1:9090 sur SERVER ; https://localhost:9090 ; compte junior et mot de passe local.

### 04. Bureau distant VNC/RDP (option)
XFCE fournit le bureau, TigerVNC et XRDP permettent d'y accéder. On garde ces ports locaux.

```bash
if [[ "${LAB_DESKTOP:-0}" == 1 ]]; then
 apt-get install -y xfce4 xrdp xorgxrdp tigervnc-standalone-server dbus-x11
 printf 'xfce4-session\n' > /home/junior/.xsession
 chown junior:junior /home/junior/.xsession
 sed -i -E '0,/^port=3389$/s//port=tcp:\/\/127.0.0.1:3389/' /etc/xrdp/xrdp.ini
 adduser xrdp ssl-cert
 systemctl restart xrdp
fi

if [[ "${LAB_DESKTOP:-0}" == 1 ]]; then systemctl is-active xrdp; else echo "Option bureau ignorée"; fi
```
Attendu : active si LAB_DESKTOP=1 ; sinon option ignorée.

Activer : sudo env LAB_DESKTOP=1 bash teach.sh --step 02 04. Puis sudo passwd junior. En junior (su - junior) : nano ~/.xstartup, écrire #!/bin/sh et exec dbus-launch --exit-with-session startxfce4 ; chmod 700 ~/.xstartup ; tigervncserver :1 -localhost yes -xstartup ~/.xstartup. Définir le mot de passe VNC. MobaXterm > Tunneling local 5901 vers 127.0.0.1:5901 sur SERVER ; session VNC localhost:5901. RDP : tunnel 3389 vers 127.0.0.1:3389, session RDP localhost:3389. Ne pas ouvrir les ports publiquement.

## TP 05

### 01. Installer QEMU et identifier KVM
QEMU construit la VM ; KVM accélère si le processeur le permet ; sinon TCG émule les instructions.

```bash
apt-get install -y qemu-system-x86 qemu-utils cloud-image-utils cpu-checker
lab_engine
if [[ $ENGINE == kvm ]]; then
 accel=(-enable-kvm -cpu host)
else
 accel=(-accel tcg,thread=multi -cpu qemu64)
fi

qemu-system-x86_64 --version
cat "$D/engine"
```
Attendu : Version de QEMU ; moteur kvm ou qemu (TCG).



### 02. Télécharger Ubuntu et préparer son disque
L'image Cloud contient déjà Ubuntu. QCOW2 est un disque virtuel extensible ; on fixe sa capacité à 12 Gio.

```bash
if [[ ! -s "$D/noble.img" ]]; then
 curl -fL --retry 3 -o "$D/noble.tmp" https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
 mv "$D/noble.tmp" "$D/noble.img"
fi
if [[ ! -f "$I/pc.qcow2" ]]; then
 qemu-img convert -O qcow2 "$D/noble.img" "$I/pc.qcow2"
 qemu-img resize "$I/pc.qcow2" 12G
fi

qemu-img info --force-share "$I/pc.qcow2"
```
Attendu : format qcow2 ; virtual size 12 GiB.



### 03. Configurer l'identité de PC
cloud-init prépare le compte lab, sa clé SSH, son nom et son réseau. Le seed ISO contient la configuration, pas le système.

```bash
[[ -f "$D/pc.key" ]] || ssh-keygen -q -t ed25519 -N '' -f "$D/pc.key"
cat > "$D/user-data" <<EOF
#cloud-config
hostname: pc
users:
  - name: lab
    uid: 1000
    groups: [sudo]
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - $(cat "$D/pc.key.pub")
ssh_pwauth: false
EOF
printf 'instance-id: vl-pc\nlocal-hostname: pc\n' > "$D/meta-data"
cat > "$D/network-config" <<'EOF'
version: 2
ethernets:
  lab0:
    match:
      macaddress: "52:54:00:77:00:20"
    set-name: lab0
    dhcp4: true
EOF
[[ -f "$I/seed.iso" ]] || cloud-localds --network-config="$D/network-config" "$I/seed.iso" "$D/user-data" "$D/meta-data"
chmod 644 "$I/pc.qcow2" "$I/seed.iso"

ls -lh "$I/seed.iso"
cat "$D/meta-data"
```
Attendu : seed.iso ; hostname pc ; compte lab.



### 04. Démarrer PC
QEMU alloue 1,5 Gio de RAM et 2 vCPU, connecte le disque et ouvre deux ports locaux : SSH 2222 et VNC 5905.

```bash
lab_engine
if [[ $ENGINE == kvm ]]; then
 accel=(-enable-kvm -cpu host)
else
 accel=(-accel tcg,thread=multi -cpu qemu64)
fi
if command -v virsh >/dev/null && v dominfo vl-pc >/dev/null 2>&1; then echo "Déjà importée"; exit; fi
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then echo "QEMU déjà actif"; exit; fi
rm -f "$D/qemu.pid"
qemu-system-x86_64 -name vl-pc-manual "${accel[@]}" -m 1536 -smp 2 \
 -drive file="$I/pc.qcow2",format=qcow2,if=virtio \
 -drive file="$I/seed.iso",format=raw,media=cdrom,readonly=on \
 -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0,mac=52:54:00:77:00:20 \
 -vnc 127.0.0.1:5 -daemonize -pidfile "$D/qemu.pid"

ss -ltn | grep ':5905'
```
Attendu : Console VNC en écoute locale.

MobaXterm > Tunneling : local 5905 vers 127.0.0.1:5905 sur SERVER. Session VNC localhost:5905. Observer le démarrage de PC.

### 05. Vérifier la connexion à PC
SSH traverse la redirection 2222. hostname et whoami prouvent qu'on est dans l'invité.

```bash
for i in $(seq 1 150); do
 if ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=3 -p 2222 lab@127.0.0.1 true 2>/dev/null; then ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo cloud-init status --wait; break; fi
 sleep 3
done

ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=5 -p 2222 lab@127.0.0.1 'hostname; whoami; free -h'
```
Attendu : pc ; lab ; environ 1,5 Gio de RAM.

Depuis SERVER : sudo ssh -i /var/lib/virtuallab/pc.key -p 2222 lab@127.0.0.1 ; dans PC : sudo passwd lab (mot de passe local personnel), exit. Tester lab dans la console VNC. SSH par mot de passe reste désactivé.

## TP 06

### 01. Installer Libvirt et l'interface Machines
Libvirt orchestre QEMU ; virsh est le client terminal ; cockpit-machines l'interface web.

```bash
apt-get install -y libvirt-daemon-system libvirt-clients virtinst cockpit-machines virt-manager
systemctl enable --now libvirtd

systemctl is-active libvirtd
v list --all
```
Attendu : active ; liste des VM.



### 02. Arrêter QEMU sans perdre le disque
On arrête l'invité avant d'importer son disque ; jamais deux hyperviseurs sur le même disque.

```bash
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then
 pid=$(cat "$D/qemu.pid")
 ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo poweroff || true
 for i in $(seq 1 120); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
 ! kill -0 "$pid" 2>/dev/null || die "QEMU encore actif"
fi

ls -lh "$I/pc.qcow2"
```
Attendu : Le disque reste présent après arrêt.



### 03. Créer le réseau privé
NAT permet l'accès Internet depuis PC. DHCP réserve l'adresse 10.77.0.20 ; SERVER est 10.77.0.1.

```bash
if ! v net-info vl-net >/dev/null 2>&1; then
 ip route | grep -q '10\.77\.0\.0/24' && die "Réseau déjà utilisé"
 cat > "$D/net.xml" <<'EOF'
<network><name>vl-net</name><forward mode='nat'/><bridge name='vlbr0'/>
<ip address='10.77.0.1' netmask='255.255.255.0'><dhcp>
<range start='10.77.0.100' end='10.77.0.200'/>
<host mac='52:54:00:77:00:20' name='pc' ip='10.77.0.20'/>
<host mac='52:54:00:77:00:10' name='server' ip='10.77.0.10'/>
<host mac='52:54:00:77:00:30' name='xen' ip='10.77.0.30'/>
</dhcp></ip></network>
EOF
 v net-define "$D/net.xml"
fi
v net-info vl-net | grep -q 'Active:.*yes' || v net-start vl-net
v net-autostart vl-net

v net-list --all
ip -br addr show vlbr0
```
Attendu : vl-net active ; 10.77.0.1/24.



### 04. Importer et démarrer PC
virt-install --import réutilise le disque existant et définit la machine avec son réseau. On ne réinstalle pas Ubuntu.

```bash
lab_engine
cpu=qemu64
[[ $ENGINE != kvm ]] || cpu=host-passthrough
if ! v dominfo vl-pc >/dev/null 2>&1; then
 virt-install --connect qemu:///system --name vl-pc --virt-type "$ENGINE" --memory 1536 --vcpus 2 --cpu "$cpu" \
 --import --os-variant generic --disk path="$I/pc.qcow2",format=qcow2,bus=virtio \
 --disk path="$I/seed.iso",device=cdrom,bus=sata --network network=vl-net,model=virtio,mac=52:54:00:77:00:20 \
 --graphics vnc,listen=127.0.0.1,port=5905 --noautoconsole --wait 0
fi
v domstate vl-pc | grep -q running || v start vl-pc
v autostart vl-pc
waitpc
v list --all

v list --all
v dumpxml vl-pc | head -n 1
```
Attendu : vl-pc running ; type kvm ou qemu.

Cockpit > Machines virtuelles > vl-pc : observer mémoire, CPU, disques, état et console.

### 05. Entrer dans PC et gérer son cycle de vie
Après import, SSH passe par l'adresse privée. virsh dominfo et domiflist montrent les ressources et le réseau.

```bash
waitpc
v dominfo vl-pc
v domiflist vl-pc

pc 'hostname; whoami; ip -br addr'
```
Attendu : pc ; lab ; 10.77.0.20.

Sur SERVER : sudo ssh -i /var/lib/virtuallab/pc.key lab@10.77.0.20 ; exit. Tester sudo virsh shutdown vl-pc ; sudo virsh domstate vl-pc ; attendre shut off puis sudo virsh start vl-pc. Ne pas supprimer la VM nécessaire au projet. virsh undefine retire une définition : notion seulement.

## TP 07

### 01. Créer un disque virtuel supplémentaire
qemu-img create crée un petit disque de démonstration pour PC.

```bash
v dominfo vl-pc >/dev/null || die "Faire TP06"
waitpc
[[ -f "$I/practice.qcow2" ]] || qemu-img create -f qcow2 "$I/practice.qcow2" 256M

qemu-img info --force-share "$I/practice.qcow2"
```
Attendu : QCOW2 256 Mio.



### 02. Ajouter le disque et observer
virsh attach-disk ajoute le disque à chaud et à la définition persistante. vdb ne doit pas être occupé.

```bash
if ! v domblklist vl-pc --inactive | grep -Fq "$I/practice.qcow2"; then
 if v domblklist vl-pc --inactive | grep -Eq '^vdb[[:space:]]'; then die "vdb occupé"; fi
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --persistent
fi
if ! v domblklist vl-pc | grep -Fq "$I/practice.qcow2"; then
 v attach-disk vl-pc "$I/practice.qcow2" vdb --targetbus virtio --driver qemu --subdriver qcow2 --serial VL_PRACTICE --live
fi

v domblklist vl-pc
pc 'lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,SERIAL'
```
Attendu : vdb 256 Mio, VL_PRACTICE ; vda reste le disque système.

Cockpit > PC > Disques. Ce disque illustre la virtualisation. Les deux disques RAID seront créés sur SERVER, pas sur PC. XE est remplacé par virsh.

## TP 03

### 01. Identifier les disques de SERVER
lsblk montre les disques et partitions. MBR/GPT sont des tables de partitions, EXT4 un système de fichiers.

```bash
apt-get install -y fdisk gdisk parted e2fsprogs
# Seulement les images du lab, jamais un disque système.

lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS
```
Attendu : Repérer le disque système ; ne jamais le formater.



### 02. Créer les disques MBR et GPT
truncate crée des images ; loop les expose en périphériques ; sfdisk partitionne ; mkfs.ext4 formate ; mount rend accessible.

```bash
for name in mbr gpt; do
 img="$D/$name.img"
 table=dos; [[ $name != gpt ]] || table=gpt
 if [[ ! -f "$img" ]]; then
  truncate -s 256M "$img"
  dev=$(loop "$img")
  printf 'label: %s\n,100M,L\n,,L\n' "$table" | sfdisk "$dev"
  partprobe "$dev"; udevadm settle
  mkfs.ext4 -q "$dev"p1
  mkfs.ext4 -q "$dev"p2
 fi
 dev=$(loop "$img")
 fdisk -l "$dev"
 mkdir -p "/mnt/virtuallab-$name"
 mountpoint -q "/mnt/virtuallab-$name" || mount "$dev"p1 "/mnt/virtuallab-$name"
 echo "Partition $name" > "/mnt/virtuallab-$name/test.txt"
done

findmnt /mnt/virtuallab-mbr
findmnt /mnt/virtuallab-gpt
cat /mnt/virtuallab-mbr/test.txt
cat /mnt/virtuallab-gpt/test.txt
```
Attendu : Deux montages ext4 ; Partition mbr et Partition gpt.

Dans Cockpit > Stockage, observer les périphériques. Les numéros loop changent selon l'hôte.

### 03. Préparer les deux membres RAID
Deux fichiers de 4 Gio, chacun avec une partition MBR de type RAID. Pas de formatage des membres individuels.

```bash
for n in 1 2; do
 img="$D/raid$n.img"
 if [[ ! -f "$img" ]]; then
  truncate -s 4G "$img"
  dev=$(loop "$img")
  printf 'label: dos\n,,fd\n' | sfdisk "$dev"
  partprobe "$dev"; udevadm settle
 fi
done
lsblk

losetup -j "$D/raid1.img"
losetup -j "$D/raid2.img"
```
Attendu : Deux périphériques loop distincts, une partition chacun.



## TP 04

### 01. Assembler le RAID 1
mdadm combine les deux partitions en miroir ; mkfs.ext4 formate le volume logique. La capacité est proche d'un seul membre.

```bash
apt-get install -y mdadm
mkdir -p /dev/md "$M"
if [[ ! -s "$D/raid.uuid" ]]; then
 [[ -f "$D/raid1.img" && -f "$D/raid2.img" ]] || die "Faire TP03"
 a="$(loop "$D/raid1.img")p1"; b="$(loop "$D/raid2.img")p1"
 [[ -b $a && -b $b && $a != "$b" ]] || die "Partitions invalides"
 if [[ -n $(blkid -s TYPE -o value "$a" || true) || -n $(blkid -s TYPE -o value "$b" || true) ]]; then die "Signature existante : vérifier"; fi
 mdadm --create /dev/md/virtuallab --name=virtuallab --level=1 --raid-devices=2 "$a" "$b" --run
 mkfs.ext4 -L VL_RAID /dev/md/virtuallab
 mdadm --detail --export /dev/md/virtuallab | sed -n 's/^MD_UUID=//p' > "$D/raid.uuid"
fi

cat /proc/mdstat
mdadm --detail /dev/md/virtuallab
```
Attendu : raid1 ; 2 membres ; [UU] après synchronisation.



### 02. Monter le volume et préparer sa persistance
Le service systemd réattache les images et assemble le RAID par UUID au démarrage. Le dossier servira au NFS.

```bash
install -m 750 scripts/raid-up.sh /usr/local/sbin/virtuallab-raid-up
cat > /etc/systemd/system/virtuallab-raid.service <<'EOF'
[Unit]
Description=VirtualLab RAID
After=local-fs.target
Before=nfs-server.service
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/virtuallab-raid-up
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now virtuallab-raid.service
mountpoint -q "$M" || die "RAID non monté"

findmnt /mnt/virtuallab-raid
systemctl is-active virtuallab-raid.service
```
Attendu : Montage ext4 ; service active.



### 03. Écrire le futur site sur le RAID
On crée index.html sur le RAID ; il sera lu ensuite par PC et LXC.

```bash
install -d -o 1000 -g 1000 -m 755 "$M/web"
[[ -f "$M/web/index.html" ]] || printf '<!doctype html><html lang="fr"><meta charset="utf-8"><title>VirtualLab</title><h1>VirtualLab opérationnel</h1><p>RAID → NFS → PC → LXC → Nginx</p></html>\n' > "$M/web/index.html"
chown 1000:1000 "$M/web/index.html"
cat /proc/mdstat
findmnt "$M"

cat /mnt/virtuallab-raid/web/index.html
cat /proc/mdstat
```
Attendu : Le fichier HTML existe ; les deux disques actifs après synchro.

RAID pédagogique sur un SSD unique. Démonstration panne : attendre [UU], identifier le membre par losetup -j /var/lib/virtuallab/raid1.img, puis suivre l'ancien guide RAID avant de réintégrer ce membre. Ne jamais faire tomber les deux.

## TP 09

### 01. Installer le serveur NFS
NFS partage le dossier RAID sur le réseau. Seul PC 10.77.0.20 est autorisé ; root_squash limite le root distant.

```bash
mountpoint -q "$M" || die "Faire TP04"
waitpc
apt-get install -y nfs-kernel-server
install -d /etc/exports.d /etc/systemd/system/nfs-server.service.d
printf '%s/web 10.77.0.20(rw,sync,root_squash,no_subtree_check)\n' "$M" > /etc/exports.d/virtuallab.exports
cat > /etc/systemd/system/nfs-server.service.d/virtuallab.conf <<'EOF'
[Unit]
Requires=virtuallab-raid.service
After=virtuallab-raid.service
EOF
systemctl daemon-reload
systemctl enable --now nfs-server
exportfs -ra

exportfs -v
systemctl is-active nfs-server
```
Attendu : Export /mnt/virtuallab-raid/web pour 10.77.0.20 ; active.



### 02. Installer le client NFS dans PC
La fonction pc exécute une commande SSH dans la VM. nfs-common fournit les outils de montage.

```bash
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y nfs-common'

pc 'dpkg -s nfs-common | grep Status'
```
Attendu : Status: install ok installed.



### 03. Monter et lire le partage
fstab enregistre le montage réseau. PC lit le fichier de SERVER comme un fichier local.

```bash
pc 'sudo mkdir -p /mnt/stockage; if ! grep -q " # virtuallab$" /etc/fstab; then echo "10.77.0.1:/mnt/virtuallab-raid/web /mnt/stockage nfs4 defaults,_netdev,nofail 0 0 # virtuallab" | sudo tee -a /etc/fstab; fi; sudo systemctl daemon-reload; mountpoint -q /mnt/stockage || sudo mount /mnt/stockage; cat /mnt/stockage/index.html'
exportfs -v

pc 'findmnt /mnt/stockage; cat /mnt/stockage/index.html'
```
Attendu : Source 10.77.0.1:/mnt/virtuallab-raid/web ; nfs4 ; HTML.

Depuis SERVER, écrire un fichier dans /mnt/virtuallab-raid/web ; depuis PC, le lire dans /mnt/stockage. C'est le premier résultat réseau concret.

## TP 08

### 01. Installer LXC et créer web
LXC partage le noyau de PC. lxc-create télécharge un système Ubuntu minimal.

```bash
waitpc
pc 'findmnt /mnt/stockage && test -r /mnt/stockage/index.html'
pc 'sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y lxc lxc-utils lxc-templates nginx'
pc 'sudo systemctl enable --now lxc-net; sudo lxc-info -n web >/dev/null 2>&1 || sudo lxc-create -n web -t download -- --dist ubuntu --release noble --arch amd64'

pc 'sudo lxc-ls --fancy'
```
Attendu : Conteneur web créé.



### 02. Démarrer et installer Nginx
lxc-start démarre le conteneur, lxc-attach exécute des commandes dedans. Nginx sert les fichiers HTTP.

```bash
pc 'sudo lxc-info -n web -sH | grep -qx RUNNING || sudo lxc-start -n web -d; for i in $(seq 1 60); do sudo lxc-attach -n web -- ip route | grep -q default && break; sleep 2; done; if ! sudo lxc-attach -n web -- dpkg-query -W nginx >/dev/null 2>&1; then sudo lxc-attach -n web -- apt-get update && sudo lxc-attach -n web -- env DEBIAN_FRONTEND=noninteractive apt-get install -y nginx || exit 1; fi; sudo lxc-attach -n web -- systemctl enable --now nginx'

pc 'sudo lxc-ls --fancy; sudo lxc-attach -n web -- systemctl is-active nginx'
```
Attendu : web RUNNING ; nginx active.



### 03. Donner le stockage distant au conteneur
On arrête web, lie /mnt/stockage à /var/www/html en lecture seule, puis redémarre. Le fichier n'est pas copié.

```bash
pc 'sudo lxc-stop -n web; sudo grep -q "^lxc.mount.entry = /mnt/stockage " /var/lib/lxc/web/config || echo "lxc.mount.entry = /mnt/stockage var/www/html none bind,ro,create=dir 0 0" | sudo tee -a /var/lib/lxc/web/config; sudo lxc-start -n web -d'

pc 'sudo lxc-attach -n web -- cat /var/www/html/index.html'
```
Attendu : Le HTML du RAID apparaît dans LXC.



### 04. Rendre le site accessible
Le proxy Nginx de PC expose le conteneur sur 8080 ; un service prépare son redémarrage. Le tunnel SSH évite d'ouvrir un port public.

```bash
pc 'sudo tee /usr/local/sbin/vl-web-proxy >/dev/null <<EOF
#!/bin/bash
set -eu
ip=""
for i in \$(seq 1 60); do ip=\$(lxc-info -n web -iH | grep -m1 -E "^[0-9]+\\." || true); [ -z "\$ip" ] || break; sleep 2; done
[ -n "\$ip" ]
printf "server { listen 8080; server_name _; location / { proxy_pass http://%s:80; } }\n" "\$ip" > /etc/nginx/sites-available/virtuallab
ln -sfn /etc/nginx/sites-available/virtuallab /etc/nginx/sites-enabled/virtuallab
nginx -t
systemctl reload nginx
EOF
sudo chmod 750 /usr/local/sbin/vl-web-proxy
sudo /usr/local/sbin/vl-web-proxy'
pc 'sudo tee /etc/systemd/system/vl-web.service >/dev/null <<EOF
[Unit]
Description=VirtualLab LXC web
Wants=network-online.target
After=network-online.target lxc-net.service nginx.service
RequiresMountsFor=/mnt/stockage
[Service]
Type=oneshot
ExecStartPre=/usr/bin/mountpoint -q /mnt/stockage
ExecStart=/bin/bash -c "lxc-info -n web -sH | grep -qx RUNNING || lxc-start -n web -d"
ExecStart=/usr/local/sbin/vl-web-proxy
RemainAfterExit=yes
[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now vl-web.service'
curl -fsS --max-time 30 --retry 10 --retry-connrefused http://10.77.0.20:8080/

curl -fsS --max-time 30 http://10.77.0.20:8080/
```
Attendu : HTML VirtualLab opérationnel.

MobaXterm > Tunneling : port local 8080 vers 10.77.0.20:8080, via SERVER. Ouvrir http://localhost:8080. Modifier index.html sur SERVER, recharger le navigateur.

## TP 10

### 01. Sauvegarder et prouver la chaîne complète
tar crée une archive, sha256sum vérifie l'intégrité, cmp compare la restauration et le contenu HTTP. Rien n'est écrasé.

```bash
mountpoint -q "$M" || die "Faire TP04"
waitpc
pc 'findmnt /mnt/stockage && sudo lxc-info -n web -sH | grep -qx RUNNING'
install -d -m 700 "$D/backups"
archive="$D/backups/web-$(date -u +%Y%m%dT%H%M%S)-$$.tar.gz"
tar -C "$M" -czf "$archive" web
sha256sum "$archive" > "$archive.sha256"
sha256sum -c "$archive.sha256"
tmp=$(mktemp -d "$D/restore.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
tar -xzf "$archive" -C "$tmp"
cmp "$M/web/index.html" "$tmp/web/index.html"
curl -fsS --max-time 30 http://10.77.0.20:8080/ > "$tmp/http.html"
cmp "$M/web/index.html" "$tmp/http.html"
pc 'sha256sum /mnt/stockage/index.html; sudo lxc-attach -n web -- sha256sum /var/www/html/index.html'
sha256sum "$M/web/index.html" "$tmp/http.html"
df -h "$M" "$D"
exportfs -v
echo "Sauvegarde vérifiée : $archive (même SSD, à copier ailleurs pour une vraie sauvegarde)"
echo "OK : fichier RAID = page HTTP."

echo 'Sauvegarde et comparaison terminées'
```
Attendu : Sauvegarde vérifiée ; fichier RAID = HTTP ; quatre sommes identiques.

Copier l'archive sur un autre support pour une vraie sauvegarde. Vérifier le cours après redémarrage séparément.
