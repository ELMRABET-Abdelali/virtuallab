#!/bin/bash
set -Eeuo pipefail
[[ $EUID == 0 && $# == 4 ]] || { echo 'Usage: bash start-cluster.sh docker|swarm|k8s MASTER_PRIVATE WORKER1_PRIVATE WORKER2_PRIVATE'; exit 2; }
apt-get update
apt-get install -y git openssh-client python3 ca-certificates curl
repo=https://github.com/ELMRABET-Abdelali/virtuallab.git
dir=/root/virtuallab
if [[ -d "$dir/.git" ]]; then
 [[ $(git -C "$dir" remote get-url origin) == "$repo" ]]
 git -C "$dir" pull --ff-only origin main
elif [[ ! -e $dir ]]; then git clone "$repo" "$dir"
else echo "Existing non-Git directory: $dir"; exit 1; fi
cd "$dir"
exec bash cluster-lab.sh "$@"
