# VirtualLab — version légère 8 Go
Ubuntu 24.04 x86-64, 4 vCPU, 8 Gio RAM, 82 Go SSD. Minimum 25 Gio libres. Version de développement, non testée sur serveur réel. KVM si disponible, QEMU TCG sinon (plus lent). Aucun Docker/Kubernetes/TrueNAS/Xen obligatoire.

```bash
git clone https://github.com/ELMRABET-Abdelali/virtuallab.git
cd virtuallab
sudo bash preflight.sh
sudo bash install.sh
sudo bash check.sh
```

`--core` et `--all` exécutent les mêmes dix chapitres. Par étape : `sudo bash install.sh --chapter NN`. Ordre 01 → 02 → 05 → 06 → 07 → 03 → 04 → 09 → 08 → 10.

Architecture : SERVER = hôte Ubuntu 10.77.0.1 (RAID1 MDADM + NFS) ; PC = VM Ubuntu 10.77.0.20 (1,5 Gio RAM, 2 vCPU, 12 Gio virtuels), conteneur LXC web/Nginx. Les disques loop sur le même SSD ne protègent pas contre sa panne. Utiliser un hôte neuf dédié.

## Accès
```bash
ssh -L 9090:127.0.0.1:9090 -L 8080:10.77.0.20:8080 -L 5905:127.0.0.1:5905 utilisateur@IP_HOTE
```
Cockpit https://localhost:9090 ; site http://localhost:8080 ; VNC localhost:5905. SFTP = SSH. Bureau optionnel : `sudo env LAB_DESKTOP=1 bash install.sh --chapter 02` ; voir guide pour VNC/RDP. FTPS extension manuelle.

[Guide](GUIDE.md) · [Interface](https://virtuallab-psi.vercel.app) · [Scripts](scripts/). `sudo bash stop.sh` demande l’arrêt des VMs sans effacer leurs données. Anciens scripts Xen et TrueNAS archivés dans scripts/advanced/ ; hors parcours obligatoire. Objectif 3 h non chronométré, TCG peut être plus lent.

## Version pédagogique : pas à pas
Depuis le dépôt, `sudo bash teach.sh 01` lance le TP 01 avec pauses, explications, commandes et résultats attendus. `sudo bash teach.sh --step 01 02` exécute une seule étape. Le mode `sudo bash install.sh` utilise ces mêmes étapes automatiquement. Consulter [CLASSROOM.md](CLASSROOM.md) et la plateforme pour les commandes manuelles. Le mot de passe de junior, la clé Windows, les transferts et les interfaces graphiques sont des exercices personnels. La nouvelle procédure doit encore être revalidée sur serveur réel. Ne pas exécuter le mode guidé et manuel en parallèle.

## Installation en un seul fichier
Sur Ubuntu 24.04 neuf, en root : télécharger `start-virtuallab.sh` depuis GitHub puis `bash start-virtuallab.sh`. Le script met à jour le dépôt existant sans le supprimer et exécute la recette complète. Les mots de passe et clés personnelles restent manuels.
