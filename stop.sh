#!/bin/bash
source "$(dirname "$0")/scripts/common.sh"
# Arrêt normal, aucune suppression de données, aucune modification de disque.
for vm in vl-xen vl-pc vl-server; do
 if v domstate "$vm" 2>/dev/null | grep -q running; then v shutdown "$vm"; fi
done
v list --all
echo "Attendre l'arrêt des invités avant de couper l'hôte. Aucun disque ni fichier supprimé."
