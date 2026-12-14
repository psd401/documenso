#!/bin/bash
# ABOUTME: Nightly backup of the prod Documenso stack (Postgres, n8n data, stack config) to S3.
# ABOUTME: Streams every archive straight to S3, so the dumps never need free space on the host's disk.
set -euo pipefail

BUCKET="psd401-documenso-backups"
DATE="${BACKUP_DATE:-$(date +%Y-%m-%d)}"
COMPOSE_DIR="${COMPOSE_DIR:-/home/ubuntu/psd401-stack}"
LOG="${BACKUP_LOG:-/var/log/psd401-backup.log}"
# A stream has no known length; this sizes the multipart chunks so dumps up to 200 GB fit.
EXPECTED_SIZE=$((200 * 1024 * 1024 * 1024))

log() { echo "[$(date -Is)] $1" >> "$LOG"; }
trap 'log "=== Backup FAILED (line $LINENO, exit $?) ==="' ERR

# Uploads stdin to a .partial key, then moves it to the final key. With pipefail, a failed
# producer stops the script before the move, so a truncated archive never gets the final name.
stream_to_s3() {
  local key="$1"
  aws s3 cp - "s3://${BUCKET}/${key}.partial" --quiet --expected-size "$EXPECTED_SIZE"
}
publish() {
  local key="$1"
  aws s3 mv "s3://${BUCKET}/${key}.partial" "s3://${BUCKET}/${key}" --quiet
  log "Uploaded: ${key}"
}

log "=== Starting backup ==="

log "Dumping Postgres..."
PGKEY="postgres/daily/${DATE}.sql.gz"
docker exec psd401-stack-postgres-1 pg_dump -U documenso -d documenso | gzip | stream_to_s3 "$PGKEY"
publish "$PGKEY"

log "Backing up n8n data..."
N8NKEY="n8n/daily/${DATE}.tar.gz"
docker run --rm -v psd401-stack_n8n_data:/data:ro alpine tar czf - -C /data . | stream_to_s3 "$N8NKEY"
publish "$N8NKEY"

log "Backing up stack config..."
CFGKEY="config/daily/${DATE}.tar.gz"
tar czf - -C "$COMPOSE_DIR" docker-compose.yml Caddyfile | stream_to_s3 "$CFGKEY"
publish "$CFGKEY"

# Feeds the missing-backup CloudWatch alarm. A failed push must not mark the backup failed.
aws cloudwatch put-metric-data --namespace PSD401/Documenso --metric-name BackupSucceeded --value 1 \
  || log "WARNING: could not push BackupSucceeded metric"

log "=== Backup complete ==="
