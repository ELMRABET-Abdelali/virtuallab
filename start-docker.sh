#!/bin/bash
set -Eeuo pipefail
[[ $EUID == 0 ]] || { echo 'Run as root'; exit 1; }
apt-get update
apt-get install -y git curl ca-certificates
repo=https://github.com/ELMRABET-Abdelali/virtuallab.git
dir=/root/virtuallab
if [[ -d "$dir/.git" ]]; then
 [[ $(git -C "$dir" remote get-url origin) == "$repo" ]]
 git -C "$dir" pull --ff-only origin main
elif [[ ! -e $dir ]]; then git clone "$repo" "$dir"
else echo "Existing non-Git directory: $dir"; exit 1; fi
cd "$dir/cluster"
bash standalone.sh
echo 'Standalone exercises remain running; Portainer 9443, Apache 8082, WordPress 8080, phpMyAdmin 8081 and 8083 (loopback except Portainer).'
