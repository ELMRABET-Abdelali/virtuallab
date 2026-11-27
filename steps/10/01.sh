#!/bin/bash
source scripts/common.sh
mountpoint -q "$M" || die "Faire TP04"
waitpc
pc 'findmnt /mnt/stockage && sudo lxc-info -n web -sH | grep -qx RUNNING'
install -d -m 700 "$D/backups"
archive="$D/backups/web-$(date -u +%Y%m%dT%H%M%S)-$$.tar.gz"
tar -C "$M" -czf "$archive" web
sha256sum "$archive" > "$archive.sha256"
sha256sum -c "$archive.sha256"
tmp=$(mktemp -d "$D/restore.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
tar -xzf "$archive" -C "$tmp"
cmp "$M/web/index.html" "$tmp/web/index.html"
curl -fsS --max-time 30 http://10.77.0.20:8080/ > "$tmp/http.html"
cmp "$M/web/index.html" "$tmp/http.html"
pc 'sha256sum /mnt/stockage/index.html; sudo lxc-attach -n web -- sha256sum /var/www/html/index.html'
sha256sum "$M/web/index.html" "$tmp/http.html"
df -h "$M" "$D"
exportfs -v
echo "Sauvegarde vérifiée : $archive (même SSD, à copier ailleurs pour une vraie sauvegarde)"
echo "OK : fichier RAID = page HTTP."

echo '--- Vérification ---'
echo 'Sauvegarde et comparaison terminées'
