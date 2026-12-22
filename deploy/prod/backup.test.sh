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
  echo "BACKUP_BUCKET=example-backups" > "$WORK/compose/backup.env"
  echo "services: {}" > "$WORK/compose/docker-compose.yml"
  echo ":80" > "$WORK/compose/Caddyfile"
  cat > "$WORK/bin/docker" <<'EOF'
#!/bin/bash
echo "$*" >> "$STUB_S3/DOCKER_CALLS"
case "$1" in
  exec) [ "${FAIL_PGDUMP:-0}" = 1 ] && { echo "partial"; exit 1; }; echo "PGDUMP-CONTENT" ;;
  run) echo "N8N-CONTENT" ;;
esac
EOF
  cat > "$WORK/bin/aws" <<'EOF'
#!/bin/bash
S3="$STUB_S3"
key() { echo "${1#s3://}" | tr '/' '_'; }
echo "$*" >> "$S3/CALLS"
case "$1 $2" in
  "s3 cp")
    if [ "$3" = "-" ]; then cat > "$S3/$(key "$4")"
    elif [[ "$3" == s3://* ]]; then
      # Real S3: a multipart server-side copy reads the source's tags unless --copy-props none,
      # and the prod role has no s3:GetObjectTagging.
      [[ " $* " == *" --copy-props none "* ]] || { echo "AccessDenied: GetObjectTagging" >&2; exit 1; }
      [ "${FAIL_COPY:-0}" = 1 ] && { echo "copy failed" >&2; exit 1; }
      cp "$S3/$(key "$3")" "$S3/$(key "$4")"
    else echo "local file upload: $3" >> "$S3/LOCAL_UPLOADS"; cp "$3" "$S3/$(key "$4")"; fi ;;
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
[ -f "$WORK/s3/example-backups_postgres_daily_2026-12-14.sql.gz" ] && pass "postgres dump published" || fail "postgres dump missing: $(ls "$WORK/s3")"
[ -f "$WORK/s3/example-backups_n8n_daily_2026-12-14.tar.gz" ] && pass "n8n archive published" || fail "n8n archive missing"
[ -f "$WORK/s3/example-backups_config_daily_2026-12-14.tar.gz" ] && pass "config archive published" || fail "config archive missing"
gzip -dc "$WORK/s3/example-backups_postgres_daily_2026-12-14.sql.gz" 2>/dev/null | grep -q PGDUMP-CONTENT && pass "postgres dump is gzip of pg_dump output" || fail "postgres dump content wrong"
# The prod instance role has no s3:DeleteObject, so the script must never move or delete objects.
grep -qE "^s3 (mv|rm)" "$WORK/s3/CALLS" && fail "uses s3 mv/rm, which needs DeleteObject: $(grep -E "^s3 (mv|rm)" "$WORK/s3/CALLS")" || pass "no s3 mv or rm"
# Staging keys must be fixed names that the next run overwrites, so failed runs cannot pile up dumps.
compgen -G "$WORK/s3/*2026-12-14*.partial" > /dev/null && fail "dated staging key found" || pass "staging keys are not dated"
[ -e "$WORK/s3/LOCAL_UPLOADS" ] && fail "staged a local file: $(cat "$WORK/s3/LOCAL_UPLOADS")" || pass "nothing staged on local disk"
[ -z "$(ls -A "$WORK/tmp")" ] && pass "TMPDIR empty" || fail "TMPDIR not empty: $(ls "$WORK/tmp")"
grep -q "BackupSucceeded" "$WORK/s3/METRICS" 2>/dev/null && pass "success metric pushed" || fail "success metric not pushed"
# Container and volume names follow the compose project, which defaults to the stack directory's name.
grep -q "^exec compose-postgres-1 " "$WORK/s3/DOCKER_CALLS" && pass "postgres container named after the compose project" || fail "postgres container name: $(cat "$WORK/s3/DOCKER_CALLS")"
grep -q -- "-v compose_n8n_data:/data:ro" "$WORK/s3/DOCKER_CALLS" && pass "n8n volume named after the compose project" || fail "n8n volume name: $(cat "$WORK/s3/DOCKER_CALLS")"
rm -rf "$WORK"

# The environment wins over backup.env.
setup
BACKUP_BUCKET=env-backups COMPOSE_PROJECT=stack run_backup; rc=$?
[ "$rc" = 0 ] && [ -f "$WORK/s3/env-backups_postgres_daily_2026-12-14.sql.gz" ] && pass "BACKUP_BUCKET from the environment wins" || fail "env bucket not used: $(ls "$WORK/s3")"
grep -q "^exec stack-postgres-1 " "$WORK/s3/DOCKER_CALLS" && pass "COMPOSE_PROJECT from the environment wins" || fail "env project not used: $(cat "$WORK/s3/DOCKER_CALLS")"
rm -rf "$WORK"

# No bucket anywhere: fail before any upload, and log it.
setup
rm "$WORK/compose/backup.env"
run_backup; rc=$?
[ "$rc" != 0 ] && pass "exits non-zero with no BACKUP_BUCKET" || fail "exit 0 with no BACKUP_BUCKET"
[ -e "$WORK/s3/CALLS" ] && fail "called aws with no bucket: $(cat "$WORK/s3/CALLS")" || pass "no aws call with no bucket"
grep -q "BACKUP_BUCKET is not set" "$WORK/backup.log" && pass "missing bucket logged" || fail "missing bucket not logged"
rm -rf "$WORK"

# pg_dump failure path
setup
FAIL_PGDUMP=1 run_backup; rc=$?
[ "$rc" != 0 ] && pass "exits non-zero when pg_dump fails" || fail "exit 0 although pg_dump failed"
[ -f "$WORK/s3/example-backups_postgres_daily_2026-12-14.sql.gz" ] && fail "truncated dump published under the final key" || pass "no final key for a failed dump"
grep -q "BackupSucceeded" "$WORK/s3/METRICS" 2>/dev/null && fail "success metric pushed after failure" || pass "no success metric after failure"
grep -qi "fail" "$WORK/backup.log" && pass "failure logged" || fail "failure not logged: $(cat "$WORK/backup.log" 2>/dev/null)"
rm -rf "$WORK"

# S3 copy failure path: a failure inside a function must still trip the ERR trap.
setup
FAIL_COPY=1 run_backup; rc=$?
[ "$rc" != 0 ] && pass "exits non-zero when the S3 copy fails" || fail "exit 0 although the S3 copy failed"
grep -q "BackupSucceeded" "$WORK/s3/METRICS" 2>/dev/null && fail "success metric pushed after copy failure" || pass "no success metric after copy failure"
grep -qi "fail" "$WORK/backup.log" && pass "copy failure logged" || fail "copy failure not logged: $(cat "$WORK/backup.log" 2>/dev/null)"
rm -rf "$WORK"

echo "failures: $FAILS"
[ "$FAILS" = 0 ]
