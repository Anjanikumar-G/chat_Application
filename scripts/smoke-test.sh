#!/usr/bin/env bash
# Runs the MySQL schema integrity smoke test. Positive checks run inside a
# transaction that is rolled back (no data left behind); the negative CHECK
# test is expected to fail and is asserted.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

set -a
# shellcheck disable=SC1091
. "${ROOT}/.env"
set +a

: "${DB_HOST:?DB_HOST not set}"
: "${DB_PORT:?DB_PORT not set}"
: "${DB_USER:?DB_USER not set}"
: "${DB_NAME:?DB_NAME not set}"
export MYSQL_PWD="${DB_PASSWORD:-}"

MYSQL="$(command -v mysql 2>/dev/null || echo /opt/homebrew/opt/mysql/bin/mysql)"

echo "==> Positive integrity checks (inside a rolled-back transaction):"
"$MYSQL" -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" "$DB_NAME" < "${ROOT}/scripts/smoke-test.sql"
echo "positive checks passed."

echo ""
echo "==> Negative CHECK test (expects failure):"
set +e
OUT="$("$MYSQL" -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" "$DB_NAME" -e \
  "INSERT INTO chats (type) VALUES ('garbage');" 2>&1)"
RC=$?
set -e
echo "$OUT"
if [ "$RC" -eq 0 ]; then
  echo "FATAL: CHECK constraint did NOT reject invalid value." >&2
  exit 1
fi
echo "CHECK constraint correctly rejected invalid chat type."

echo ""
echo "All smoke tests passed (transaction rolled back; database untouched)."
