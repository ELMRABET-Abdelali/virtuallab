#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
source scripts/common.sh
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 ]] || die "Ubuntu 24.04 requis"
exec > >(tee -a /var/log/virtuallab.log) 2>&1
trap 'echo "Echec ligne $LINENO : /var/log/virtuallab.log" >&2' ERR
mode=--core
[[ $# == 0 ]] || mode=$1
case "$mode" in
 --core) kvm; order="01 02 05 06 03 04 09 08";;
 --all) kvm; order="01 02 05 06 03 04 09 08 10 07";;
 --chapter) [[ $# == 2 && $2 =~ ^(0[1-9]|10)$ ]] || die "Chapitre 01 à 10"; order=$2;;
 --preflight) bash preflight.sh; exit;;
 *) die "Options: --core, --all, --chapter NN, --preflight";;
esac
if [[ $mode == --core || $mode == --all ]]; then
 [[ $(awk '/MemTotal/{print $2}' /proc/meminfo) -ge 5500000 ]] || die "6 Gio RAM minimum core"
 [[ $(df -Pk /var/lib | awk 'END{print $4}') -ge 15000000 ]] || die "15 Gio libres minimum"
fi
for n in $order; do echo "=== TP $n ==="; bash "scripts/$n.sh"; done
if [[ $mode == --core || $mode == --all ]]; then bash check.sh; else echo "Chapitre exécuté. Vérifier avec le guide."; fi
