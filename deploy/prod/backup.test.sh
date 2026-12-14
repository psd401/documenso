#!/bin/bash
# ABOUTME: Tests deploy/prod/backup.sh against stub docker/aws commands, with no real S3 or Docker.
# ABOUTME: Checks dumps stream to S3 without local staging and that a failed pg_dump never publishes a final key.
# pass and fail always return 0, so "A && pass || fail" chains are safe here.
# shellcheck disable=SC2015
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$HERE/backup.sh"
FAILS=0

fail() { echo "FAIL: $1"; FAILS=$((FAILS + 1)); }
pass() { echo "ok: $1"; }

setup() {
  WORK="$(mktemp -d)"
  mkdir -p "$WORK/bin" "$WORK/s3" "$WORK/compose" "$WORK/tmp"
  echo "services: {}" > "$WORK/compose/docker-compose.yml"
  echo ":80" > "$WORK/compose/Caddyfile"
  cat > "$WORK/bin/docker" <<'EOF'
#!/bin/bash
case "$1" in
  exec) [ "${FAIL_PGDUMP:-0}" = 1 ] && { echo "partial"; exit 1; }; echo "PGDUMP-CONTENT" ;;
  run) echo "N8N-CONTENT" ;;
esac
EOF
  cat > "$WORK/bin/aws" <<'EOF'
#!/bin/bash
S3="$STUB_S3"
key() { echo "${1#s3://}" | tr '/' '_'; }
case "$1 $2" in
  "s3 cp") [ "$3" = "-" ] || { echo "local file upload: $3" >> "$S3/LOCAL_UPLOADS"; cp "$3" "$S3/$(key "$4")"; exit 0; }; cat > "$S3/$(key "$4")" ;;
  "s3 mv") mv "$S3/$(key "$3")" "$S3/$(key "$4")" ;;
  "cloudwatch put-metric-data") echo "$*" >> "$S3/METRICS" ;;
  *) echo "unexpected aws call: $*" >&2; exit 2 ;;
esac
EOF
  chmod +x "$WORK/bin/docker" "$WORK/bin/aws"
}

run_backup() {
  PATH="$WORK/bin:$PATH" STUB_S3="$WORK/s3" TMPDIR="$WORK/tmp" \
    COMPOSE_DIR="$WORK/compose" BACKUP_LOG="$WORK/backup.log" BACKUP_DATE=2026-12-14 \
    bash "$SCRIPT" > "$WORK/out.log" 2>&1
}

[ -f "$SCRIPT" ] || { echo "FAIL: $SCRIPT does not exist"; exit 1; }

# Success path
setup
run_backup; rc=$?
[ "$rc" = 0 ] && pass "exits 0 on success" || fail "exit code $rc on success: $(cat "$WORK/out.log")"
[ -f "$WORK/s3/psd401-documenso-backups_postgres_daily_2026-12-14.sql.gz" ] && pass "postgres dump published" || fail "postgres dump missing: $(ls "$WORK/s3")"
[ -f "$WORK/s3/psd401-documenso-backups_n8n_daily_2026-12-14.tar.gz" ] && pass "n8n archive published" || fail "n8n archive missing"
[ -f "$WORK/s3/psd401-documenso-backups_config_daily_2026-12-14.tar.gz" ] && pass "config archive published" || fail "config archive missing"
gzip -dc "$WORK/s3/psd401-documenso-backups_postgres_daily_2026-12-14.sql.gz" 2>/dev/null | grep -q PGDUMP-CONTENT && pass "postgres dump is gzip of pg_dump output" || fail "postgres dump content wrong"
compgen -G "$WORK/s3/*.partial" > /dev/null && fail "partial key left behind" || pass "no partial key left"
[ -e "$WORK/s3/LOCAL_UPLOADS" ] && fail "staged a local file: $(cat "$WORK/s3/LOCAL_UPLOADS")" || pass "nothing staged on local disk"
[ -z "$(ls -A "$WORK/tmp")" ] && pass "TMPDIR empty" || fail "TMPDIR not empty: $(ls "$WORK/tmp")"
grep -q "BackupSucceeded" "$WORK/s3/METRICS" 2>/dev/null && pass "success metric pushed" || fail "success metric not pushed"
rm -rf "$WORK"

# pg_dump failure path
setup
FAIL_PGDUMP=1 run_backup; rc=$?
[ "$rc" != 0 ] && pass "exits non-zero when pg_dump fails" || fail "exit 0 although pg_dump failed"
[ -f "$WORK/s3/psd401-documenso-backups_postgres_daily_2026-12-14.sql.gz" ] && fail "truncated dump published under the final key" || pass "no final key for a failed dump"
grep -q "BackupSucceeded" "$WORK/s3/METRICS" 2>/dev/null && fail "success metric pushed after failure" || pass "no success metric after failure"
grep -qi "fail" "$WORK/backup.log" && pass "failure logged" || fail "failure not logged: $(cat "$WORK/backup.log" 2>/dev/null)"
rm -rf "$WORK"

echo "failures: $FAILS"
[ "$FAILS" = 0 ]
