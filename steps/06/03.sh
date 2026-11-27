#!/bin/bash
source scripts/common.sh
if ! v net-info vl-net >/dev/null 2>&1; then
 ip route | grep -q '10\.77\.0\.0/24' && die "Réseau déjà utilisé"
 cat > "$D/net.xml" <<'EOF'
<network><name>vl-net</name><forward mode='nat'/><bridge name='vlbr0'/>
<ip address='10.77.0.1' netmask='255.255.255.0'><dhcp>
<range start='10.77.0.100' end='10.77.0.200'/>
<host mac='52:54:00:77:00:20' name='pc' ip='10.77.0.20'/>
<host mac='52:54:00:77:00:10' name='server' ip='10.77.0.10'/>
<host mac='52:54:00:77:00:30' name='xen' ip='10.77.0.30'/>
</dhcp></ip></network>
EOF
 v net-define "$D/net.xml"
fi
v net-info vl-net | grep -q 'Active:.*yes' || v net-start vl-net
v net-autostart vl-net

echo '--- Vérification ---'
v net-list --all
ip -br addr show vlbr0
