#!/bin/bash
source "$(dirname "$0")/common.sh"
apt-get install -y qemu-system-x86 qemu-utils cloud-image-utils cpu-checker
lab_engine
if [[ $ENGINE == kvm ]]; then
 accel=(-enable-kvm -cpu host)
else
 accel=(-accel tcg,thread=multi -cpu qemu64)
fi
if [[ ! -s "$D/noble.img" ]]; then
 curl -fL --retry 3 -o "$D/noble.tmp" https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
 mv "$D/noble.tmp" "$D/noble.img"
fi
if [[ ! -f "$I/pc.qcow2" ]]; then
 qemu-img convert -O qcow2 "$D/noble.img" "$I/pc.qcow2"
 qemu-img resize "$I/pc.qcow2" 12G
fi
[[ -f "$D/pc.key" ]] || ssh-keygen -q -t ed25519 -N '' -f "$D/pc.key"
cat > "$D/user-data" <<EOF
#cloud-config
hostname: pc
users:
  - name: lab
    uid: 1000
    groups: [sudo]
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - $(cat "$D/pc.key.pub")
ssh_pwauth: false
EOF
printf 'instance-id: vl-pc\nlocal-hostname: pc\n' > "$D/meta-data"
cat > "$D/network-config" <<'EOF'
version: 2
ethernets:
  lab0:
    match:
      macaddress: "52:54:00:77:00:20"
    set-name: lab0
    dhcp4: true
EOF
[[ -f "$I/seed.iso" ]] || cloud-localds --network-config="$D/network-config" "$I/seed.iso" "$D/user-data" "$D/meta-data"
chmod 644 "$I/pc.qcow2" "$I/seed.iso"
if command -v virsh >/dev/null && v dominfo vl-pc >/dev/null 2>&1; then echo "Déjà importée"; exit; fi
if [[ -f "$D/qemu.pid" ]] && kill -0 "$(cat "$D/qemu.pid")" 2>/dev/null; then echo "QEMU déjà actif"; exit; fi
rm -f "$D/qemu.pid"
qemu-system-x86_64 -name vl-pc-manual "${accel[@]}" -m 1536 -smp 2 \
 -drive file="$I/pc.qcow2",format=qcow2,if=virtio \
 -drive file="$I/seed.iso",format=raw,media=cdrom,readonly=on \
 -netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0,mac=52:54:00:77:00:20 \
 -vnc 127.0.0.1:5 -daemonize -pidfile "$D/qemu.pid"
for i in $(seq 1 150); do
 if ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -o ConnectTimeout=3 -p 2222 lab@127.0.0.1 true 2>/dev/null; then ssh -i "$D/pc.key" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile="$D/known_hosts" -p 2222 lab@127.0.0.1 sudo cloud-init status --wait; exit 0; fi
 sleep 3
done
die "PC QEMU inaccessible"
