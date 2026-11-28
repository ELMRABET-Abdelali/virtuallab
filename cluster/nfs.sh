#!/bin/bash
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
dir=${1:?} ; shift
[[ $dir == /srv/vl-cluster/swarm-wp || $dir == /srv/vl-cluster/k8s-wp ]]
[[ $# == 2 || $# == 3 ]]
apt-get update
apt-get install -y nfs-kernel-server nfs-common
install -d -m 755 "$dir" /etc/exports.d
# no_root_squash is deliberately limited to these dedicated lab node IPs:
# the WordPress entrypoint and CSI need to manage file ownership.
{ printf '%s' "$dir"; for peer in "$@"; do printf ' %s(rw,sync,no_subtree_check,no_root_squash)' "$peer"; done; printf '\n'; } > "/etc/exports.d/vl-$(basename "$dir").exports"
systemctl enable --now nfs-server
exportfs -ra
exportfs -v
