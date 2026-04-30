#!/usr/bin/env bash
set -euo pipefail

cd /srv/sites/vaultwarden

set -a
source <(grep -v '^\s*#' .env | grep -v '^\s*$')
set +a

: "${BACKUP_SSH_KEY:?BACKUP_SSH_KEY not set in .env}"
: "${BACKUP_TARGET_USER:?BACKUP_TARGET_USER not set in .env}"
: "${BACKUP_TARGET_HOST:?BACKUP_TARGET_HOST not set in .env}"
: "${BACKUP_TARGET_DIR:?BACKUP_TARGET_DIR not set in .env}"

[[ -r "${BACKUP_SSH_KEY}" ]] || { echo "SSH key not readable: ${BACKUP_SSH_KEY}" >&2; exit 1; }

echo "backup starting: $(date -Is)"

docker compose stop vaultwarden

rsync -a --delete \
  -e "ssh -i ${BACKUP_SSH_KEY} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o UpdateHostKeys=no" \
  --exclude='icon_cache/' \
  --exclude='tmp/' \
  --exclude='vaultwarden.log' \
  --exclude='db.sqlite3-wal' \
  --exclude='db.sqlite3-shm' \
  ./data/ "${BACKUP_TARGET_USER}@${BACKUP_TARGET_HOST}:${BACKUP_TARGET_DIR}/"

docker compose start vaultwarden

echo "backup completed: $(date -Is)"

