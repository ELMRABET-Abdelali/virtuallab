#!/bin/bash
source scripts/common.sh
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

echo '--- Vérification ---'
ls -lh "$I/seed.iso"
cat "$D/meta-data"
