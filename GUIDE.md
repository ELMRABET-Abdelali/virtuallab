# Guide VirtualLab — édition atelier

Le parcours détaillé est maintenant dans [CLASSROOM.md](CLASSROOM.md) et sur https://virtuallab-psi.vercel.app. Les anciens scripts monolithiques sont remplacés par les fichiers steps/NN/XX.sh.

Pour une séance : `sudo bash teach.sh 01`. Pour une étape unique : `sudo bash teach.sh --step 01 02`. Pour l'installation sans pause : `sudo bash install.sh`. Les manipulations personnelles de mot de passe, clé privée, transfert SFTP et accès VNC sont expliquées dans la plateforme et nécessitent l'intervention de l'étudiant.

Configuration cible Ubuntu 24.04 x86-64, 4 vCPU, 8 Go RAM, 82 Go SSD. KVM si disponible, sinon TCG. SERVER est l'hôte Ubuntu (RAID/NFS), PC une VM (LXC/Nginx). Pas de deuxième VM lourde ni TrueNAS/XCP-ng obligatoires. Les fichiers loop sont des disques pédagogiques sur un seul SSD. Les tests d'intégration de la nouvelle version et le test sur Akamai restent nécessaires.
