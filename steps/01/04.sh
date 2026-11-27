#!/bin/bash
source scripts/common.sh
printf '#!/bin/bash\necho "Heure système :"\ndate\n' > /home/junior/WORKSPACE/scripts/check_time.sh
chown junior:junior /home/junior/WORKSPACE/scripts/check_time.sh
chmod 750 /home/junior/WORKSPACE/scripts/check_time.sh
runuser -u junior -- /home/junior/WORKSPACE/scripts/check_time.sh

echo '--- Vérification ---'
cat /home/junior/WORKSPACE/scripts/check_time.sh
ls -l /home/junior/WORKSPACE/scripts/check_time.sh
