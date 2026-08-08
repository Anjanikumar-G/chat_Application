#!/usr/bin/env bash
# Runs the schema integrity smoke test (a single transaction that is rolled
# back, so no data is left behind).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

set -a
# shellcheck disable=SC1091
. "${ROOT}/.env"
set +a

if [[ -z "${DATABASE_URL:-}" ]]; then
  echo "FATAL: DATABASE_URL not set (copy .env.example to .env)" >&2
  exit 1
fi

PSQL="$(command -v psql 2>/dev/null || true)"
if [[ -z "$PSQL" && -x "/opt/homebrew/opt/postgresql@16/bin/psql" ]]; then
  PSQL="/opt/homebrew/opt/postgresql@16/bin/psql"
fi
if [[ -z "$PSQL" ]]; then
  echo "FATAL: psql not found on PATH" >&2
  exit 1
fi

"$PSQL" "$DATABASE_URL" -P pager=off -v ON_ERROR_STOP=1 -f "${ROOT}/scripts/smoke-test.sql"
echo ""
echo "Smoke test passed (transaction rolled back; database untouched)."