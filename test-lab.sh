#!/bin/bash
# Real installation and verification on a fresh, disposable Ubuntu 24.04 host.
set -Eeuo pipefail
cd "$(dirname "$0")"
[[ $EUID == 0 ]] || { echo "Use sudo bash test-lab.sh"; exit 1; }
export LC_ALL=C
start=$(date +%s)
report=/var/log/virtuallab-receipt.log
exec > >(tee -a "$report") 2>&1
trap 'rc=$?; echo "RESULT: FAILED (exit $rc, line $LINENO)"; echo "See $report and /var/log/virtuallab.log"; exit "$rc"' ERR
echo "=== VirtualLab actual execution $(date -u -Is) ==="
git rev-parse HEAD 2>/dev/null || true
bash preflight.sh
source /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 24.04 && $(uname -m) == x86_64 ]]
[[ $(awk '/MemTotal/{print $2}' /proc/meminfo) -ge 5500000 ]]
[[ $(df -Pk /var/lib | awk 'END{print $4}') -ge 25000000 ]]
for n in 01 02 05 06 07 03 04 09 08 10; do
 t=$(date +%s)
 echo "=== BEGIN TP $n $(date -u -Is) ==="
 bash install.sh --chapter "$n"
 echo "=== PASS TP $n : $(($(date +%s)-t)) seconds ==="
done
bash check.sh
echo "=== Cockpit and VNC endpoints ==="
curl --insecure --fail --silent --show-error --max-time 15 https://127.0.0.1:9090/ping
echo
python3 - <<'PY'
import socket
with socket.create_connection(("127.0.0.1", 5905), timeout=10) as s:
    banner=s.recv(12)
    assert banner.startswith(b"RFB "), repr(banner)
    print("PASS VNC protocol banner:",banner.decode().strip())
PY
echo "=== Real shared-file publication ==="
M=/mnt/virtuallab-raid
probe="$M/web/virtuallab-probe.txt"
[[ ! -e "$probe" ]]
trap 'rm -f -- "$probe"' EXIT
token="VirtualLab actual HTTP proof $(date -u -Is)"
printf '%s\n' "$token" > "$probe"
actual=$(curl -fsS --max-time 30 http://10.77.0.20:8080/virtuallab-probe.txt)
[[ "$actual" == "$token" ]]
echo "PASS: unique file written to RAID, delivered through NFS and LXC HTTP"
rm -f -- "$probe"
trap - EXIT
echo "=== RAID health and network ==="
cat /proc/mdstat
mdadm --detail /dev/md/virtuallab
virsh -c qemu:///system list --all
virsh -c qemu:///system net-list --all
echo "RESULT: CORE INSTALL AND LIVE CHECKS PASSED IN $(($(date +%s)-start)) SECONDS"
echo "Not covered by this automated receipt: GUI interaction with VNC/RDP, RAID fault injection and rebuild, reboot persistence, FTPS."
echo "Report: $report"
