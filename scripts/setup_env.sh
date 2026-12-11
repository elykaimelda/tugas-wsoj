#!/bin/bash
export PATH=$PATH:/usr/sbin:/sbin
apt update && apt install -y curl jq apache2 rsync openssh-server git sudo
systemctl enable --now ssh apache2
useradd -m -s /bin/bash pipeline_bot 2>/dev/null || true
useradd -m -s /bin/bash backup_user 2>/dev/null || true
mkdir -p /opt/pipeline_cuaca/{scripts,data/raw,data/clean,logs,archive,web} /var/www/pawsoj /home/backup_user/cuaca_backup
chown -R pipeline_bot:pipeline_bot /opt/pipeline_cuaca
chown -R pipeline_bot:www-data /var/www/pawsoj
chmod -R 775 /var/www/pawsoj
chown -R backup_user:backup_user /home/backup_user/cuaca_backup
