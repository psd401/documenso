#!/bin/bash
# ABOUTME: Nightly backup of the prod Documenso stack (Postgres, n8n data, stack config) to S3.
# ABOUTME: Streams every archive straight to S3, so the dumps never need free space on the host's disk.
# -E (errtrace) makes the ERR trap fire for failures inside functions too.
set -Eeuo pipefail

# Host-specific values stay on the host, not in this public repo (standard 22 Part E). The script
# runs from the stack directory, so that is the default COMPOSE_DIR, and it reads BACKUP_BUCKET (and
# optionally COMPOSE_PROJECT) from backup.env there. Values already in the environment win.
COMPOSE_DIR="${COMPOSE_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
if [ -f "$COMPOSE_DIR/backup.env" ]; then
  # shellcheck disable=SC1091
  BACKUP_BUCKET="${BACKUP_BUCKET:-$(. "$COMPOSE_DIR/backup.env" && echo "${BACKUP_BUCKET:-}")}"
  # shellcheck disable=SC1091
  COMPOSE_PROJECT="${COMPOSE_PROJECT:-$(. "$COMPOSE_DIR/backup.env" && echo "${COMPOSE_PROJECT:-}")}"
fi
DATE="${BACKUP_DATE:-$(date +%Y-%m-%d)}"
LOG="${BACKUP_LOG:-/var/log/psd401-backup.log}"
# docker compose names containers and volumes after the project, which defaults to the stack
# directory's name.
COMPOSE_PROJECT="${COMPOSE_PROJECT:-$(basename "$COMPOSE_DIR")}"
BUCKET="${BACKUP_BUCKET:-}"
# A stream has no known length; this sizes the multipart chunks so dumps up to 200 GB fit.
EXPECTED_SIZE=$((200 * 1024 * 1024 * 1024))

log() { echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] $1" >> "$LOG"; }
trap 'log "=== Backup FAILED (line $LINENO, exit $?) ==="' ERR

if [ -z "$BUCKET" ]; then
  log "=== Backup FAILED: BACKUP_BUCKET is not set (environment or $COMPOSE_DIR/backup.env) ==="
  echo "backup.sh: BACKUP_BUCKET is not set (environment or $COMPOSE_DIR/backup.env)" >&2
  exit 1
fi

# Uploads stdin to a fixed staging key per archive, then copies it server-side to the dated key.
# With pipefail, a failed producer stops the script before the copy, so a truncated archive never
# gets a dated name. The instance role has no s3:DeleteObject, so nothing is moved or deleted:
# each run overwrites the same staging key instead, and at most one extra copy per archive exists.
stream_to_s3() {
  local name="$1"
  aws s3 cp - "s3://${BUCKET}/staging/${name}.partial" --quiet --expected-size "$EXPECTED_SIZE"
}
publish() {
  local name="$1" key="$2"
  # --copy-props none: a multipart copy otherwise reads the source's tags, and the role has no
  # s3:GetObjectTagging (the dumps are over the multipart threshold; seen on prod 2026-12-15).
  aws s3 cp "s3://${BUCKET}/staging/${name}.partial" "s3://${BUCKET}/${key}" --quiet --copy-props none
  log "Uploaded: ${key}"
}

log "=== Starting backup ==="

log "Dumping Postgres..."
PGKEY="postgres/daily/${DATE}.sql.gz"
docker exec "${COMPOSE_PROJECT}-postgres-1" pg_dump -U documenso -d documenso | gzip | stream_to_s3 postgres.sql.gz
publish postgres.sql.gz "$PGKEY"

log "Backing up n8n data..."
N8NKEY="n8n/daily/${DATE}.tar.gz"
docker run --rm -v "${COMPOSE_PROJECT}_n8n_data:/data:ro" alpine tar czf - -C /data . | stream_to_s3 n8n-data.tar.gz
publish n8n-data.tar.gz "$N8NKEY"

log "Backing up stack config..."
CFGKEY="config/daily/${DATE}.tar.gz"
tar czf - -C "$COMPOSE_DIR" docker-compose.yml Caddyfile | stream_to_s3 stack-config.tar.gz
publish stack-config.tar.gz "$CFGKEY"

# Feeds the missing-backup CloudWatch alarm. A failed push must not mark the backup failed.
aws cloudwatch put-metric-data --namespace PSD401/Documenso --metric-name BackupSucceeded --value 1 \
  || log "WARNING: could not push BackupSucceeded metric"

log "=== Backup complete ==="
