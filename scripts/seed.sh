#!/usr/bin/env bash
# Seeds chat_db with sample data. Idempotent — safe to run repeatedly.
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

echo "==> Seeding ${DB_NAME} ..."
"$MYSQL" -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" "$DB_NAME" < "${ROOT}/scripts/seed.sql"
echo "==> Seed complete."
