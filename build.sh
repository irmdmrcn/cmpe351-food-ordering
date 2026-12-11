#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
DB="${1:-lezzet_duragi}"
PSQL=(psql -X -v ON_ERROR_STOP=1 -d "$DB")
if [[ "$("${PSQL[@]}" -Atc "SELECT EXISTS(SELECT 1 FROM pg_namespace WHERE nspname='food')")" == t ]]; then
  if [[ "${RESET:-0}" != 1 ]]; then
    echo 'food schema already exists; use a fresh database or explicitly set RESET=1 to delete and rebuild it' >&2
    exit 1
  fi
  "${PSQL[@]}" -c 'DROP SCHEMA food CASCADE'
fi
for file in sql/01_schema.sql sql/02_seed.sql sql/03_views.sql sql/05_checks.sql; do
  echo "Running $file"
  "${PSQL[@]}" -f "$file"
done
echo 'Build completed. Run sql/04_queries.sql separately to inspect the reports.'
