# VirtualLab — de Linux au site web
Version de développement, non validée sur machine réelle. Ubuntu 24.04 x86-64 dédié au laboratoire.

```bash
git clone https://github.com/ELMRABET-Abdelali/virtuallab.git
cd virtuallab
sudo bash preflight.sh
sudo bash install.sh --core
sudo bash check.sh
```
Core: Ubuntu → accès distant → QEMU → Libvirt → partitions → RAID1 → NFS → PC → LXC/Nginx. 6 Gio RAM/15 Gio libres minimum de précontrôle, 8 Gio/40 Gio conseillés. Complet: 16 Gio/160 Gio et nested KVM. Aucun Docker/Kubernetes. Les images loop sont pédagogiques et ne protègent pas le SSD physique. Ne jamais formater le disque système.

Accès depuis le poste:
```bash
ssh -L 9090:127.0.0.1:9090 -L 8080:10.77.0.20:8080 -L 5905:127.0.0.1:5905 utilisateur@IP_HOTE
```
Cockpit https://localhost:9090 ; site http://localhost:8080 ; VNC localhost:5905. SFTP = SSH. `sudo env LAB_DESKTOP=1 bash install.sh --chapter 02` ajoute XFCE/XRDP/VNC. FTP/FTPS: exercice manuel isolé.

Ordre 01 → 02 → 05 → 06 → 03 → 04 → 09 → 08 → 10 → 07. Chaque chapitre: `sudo bash install.sh --chapter NN`. Voir [GUIDE.md](GUIDE.md) et [interface](site/index.html). Pour les appliances:
```bash
sudo env TRUENAS_ISO=/chemin/nas.iso XCP_ISO=/chemin/xcp.iso bash install.sh --all
sudo bash appliance.sh nas
```
Ou fournir TRUENAS_IMAGE et XCP_IMAGE préinstallées, non distribuées ici. Les scripts définissent les VMs; installation et configuration NAS/Xen à faire et vérifier. Arrêter TrueNAS avant Xen (et repasser sur NFS Linux). Trois heures: objectif avec images et paquets préchargés, non mesuré.

## Plateforme pédagogique
https://virtuallab-psi.vercel.app — site statique, progression personnelle, pas un moniteur connecté à l'hôte. Déploiement direct Vercel, liaison GitHub à configurer. Les scripts du cours sont consultables dans l'onglet Pratiquer. `sudo bash stop.sh` demande l'arrêt normal des VMs, sans supprimer leurs données.
