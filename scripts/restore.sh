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

# Require explicit confirmation
read -rp "This will OVERWRITE /srv/sites/vaultwarden/data with the latest Synology backup. Type 'restore' to continue: " confirm
[[ "${confirm}" == "restore" ]] || { echo "Aborted."; exit 1; }

echo "Restore starting: $(date -Is)"

docker compose stop vaultwarden

SAFETY="data.before-restore-$(date +%Y%m%d_%H%M%S)"
if [[ -d data ]]; then
  mv data "${SAFETY}"
  echo "previous data moved to: ${SAFETY}"
fi

mkdir -p data
rsync -av \
  -e "ssh -i ${BACKUP_SSH_KEY} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o UpdateHostKeys=no" \
  "${BACKUP_TARGET_USER}@${BACKUP_TARGET_HOST}:${BACKUP_TARGET_DIR}/" \
  ./data/

docker compose start vaultwarden

echo "Restore completed: $(date -Is)"
echo "Verify by logging in at https://${VAULTWARDEN_DOMAIN}"
echo "If everything works, you can later: rm -rf ${SAFETY}"

