#!/bin/bash
set -Eeuo pipefail
export LC_ALL=C
trap 'rc=$?; echo "ERREUR installation (code $rc, ligne $LINENO). Voir /var/log/virtuallab-receipt.log et /var/log/virtuallab.log." >&2; exit "$rc"' ERR
[[ $EUID -eq 0 ]] || { echo "Lancer sudo bash start-virtuallab.sh"; exit 1; }
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 && $(uname -m) == x86_64 ]] || { echo "Ubuntu 24.04 x86-64 requis"; exit 1; }
echo "=== Preparation du serveur ==="
apt-get update
apt-get install -y git ca-certificates
repo=https://github.com/ELMRABET-Abdelali/virtuallab.git
dir=/root/virtuallab
if [[ -d "$dir/.git" ]]; then
  [[ $(git -C "$dir" remote get-url origin) == "$repo" ]] || { echo "Dépôt différent : $dir"; exit 1; }
  git -C "$dir" pull --ff-only origin main
elif [[ -e "$dir" ]]; then
  echo "Dossier existant sans dépôt Git : $dir ; ne rien supprimer automatiquement."; exit 1
else
  git clone "$repo" "$dir"
fi
cd "$dir"
echo "=== Installation et verifications des dix TP ==="
bash test-lab.sh
echo "=== ACCES DEPUIS WINDOWS ==="
echo "Dans un second terminal Windows :"
echo "ssh -L 9090:127.0.0.1:9090 -L 5905:127.0.0.1:5905 -L 8080:10.77.0.20:8080 root@IP_DU_SERVEUR"
echo "Cockpit https://localhost:9090 ; VNC localhost:5905 ; site http://localhost:8080"
echo "Pour définir le mot de passe local de junior : passwd junior"
echo "Rapport : /var/log/virtuallab-receipt.log"
