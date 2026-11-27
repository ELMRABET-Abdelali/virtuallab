#!/bin/bash
source scripts/common.sh
id junior >/dev/null 2>&1 || adduser --disabled-password --gecos '' junior
usermod -aG sudo junior

echo '--- Vérification ---'
id junior
getent passwd junior
