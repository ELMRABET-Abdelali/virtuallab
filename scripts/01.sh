#!/bin/bash
source "$(dirname "$0")/common.sh"
apt-get update
apt-get install -y curl wget nano vim git htop tree sudo openssh-client
id junior >/dev/null 2>&1 || adduser --disabled-password --gecos '' junior
usermod -aG sudo junior
install -d -o junior -g junior /home/junior/WORKSPACE/{scripts,logs,backup}
printf '#!/bin/bash\necho "Heure système :"\ndate\n' > /home/junior/WORKSPACE/scripts/check_time.sh
chown junior:junior /home/junior/WORKSPACE/scripts/check_time.sh
chmod 750 /home/junior/WORKSPACE/scripts/check_time.sh
runuser -u junior -- /home/junior/WORKSPACE/scripts/check_time.sh
