#!/bin/bash
source scripts/common.sh
waitpc
v dominfo vl-pc
v domiflist vl-pc

echo '--- Vérification ---'
pc 'hostname; whoami; ip -br addr'
