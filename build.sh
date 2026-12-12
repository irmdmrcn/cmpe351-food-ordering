#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

DB="${1:-lezzet_duragi}"
PSQL=(psql -X -v ON_ERROR_STOP=1 -d "$DB")

if [[ "$("${PSQL[@]}" -Atc "SELECT EXISTS(SELECT 1 FROM pg_namespace WHERE nspname='food')")" == t ]]; then
    if [[ "${RESET:-0}" != 1 ]]; then
        echo "food schema already exists"
        exit 1
    fi
    "${PSQL[@]}" -c 'DROP SCHEMA food CASCADE'
fi

for file in \
    sql/01_schema.sql \
    sql/06_seed.sql \
    sql/02_functions.sql \
    sql/03_triggers.sql \
    sql/04_views.sql \
    sql/05_security.sql \
    sql/07_indexes.sql \
    sql/08_integrity.sql \
    sql/20_tests.sql \
    sql/21_security_tests.sql \
    sql/22_routine_smoke_tests.sql \
    sql/23_atomic_tests.sql \
    sql/24_integrity_tests.sql
do
    echo "Running $file"
    "${PSQL[@]}" -f "$file"
done

echo "Build completed successfully"