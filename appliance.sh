#!/bin/bash
source "$(dirname "$0")/scripts/common.sh"
case "$1" in nas) target=vl-server; other=vl-xen;; xen) target=vl-xen; other=vl-server;; *) die "nas|xen";; esac
v dominfo "$target" >/dev/null || die "Créer la VM"
if v domstate "$other" 2>/dev/null | grep -q running; then die "Arrêter $other proprement"; fi
if v domstate "$target" | grep -q running; then exit; fi
[[ $(awk '/MemAvailable/{print $2}' /proc/meminfo) -ge 8500000 ]] || die "RAM disponible insuffisante"
v start "$target"
