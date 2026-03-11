#!/bin/bash

DB_NAME="ml_alm"
DB_USER="iaroslav"
BACKUP_DIR="/Users/iaroslav/Desktop/работа документы/sql_proect/backup_dir"
DATE=$(date +%Y%m%d_%H%M%S)

/Applications/Postgres.app/Contents/Versions/17/bin/pg_dump -U $DB_USER $DB_NAME > "$BACKUP_DIR/backup_$DATE.sql"

echo "Бэкап сохранен: $BACKUP_DIR/backup_$DATE.sql"

# To make backup (in terminal):
# 1) chmod +x "/Users/iaroslav/Desktop/работа документы/sql_proect/pg_backup.sh"
#    do this only once
# 2) "/Users/iaroslav/Desktop/работа документы/sql_proect/pg_backup.sh"

# To make backup automatic (in terminal):
# 1) crontab -e
# 2) 0 0 1 * */Users/iaroslav/Desktop/работа\ документы/sql_proect/pg_backup.sh
# The script will be executed on the first day of every month 

# In both cases you should replace DM_NAKE, DB_USER, BACKUP_DIR and paths with actual data