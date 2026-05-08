#!/usr/bin/env bash
# ============================================================
# run_phase9_demo.sh  —  Phase 9 ORM track runner
#
# Executes 09 → 10 → 11 against the parallel `phase9_friendly_cars`
# database. Kept separate from run_demo.sh because the Phase 9
# Customer table uses a JSON address column, which is incompatible
# with the relational track's customerAddress VARCHAR.
#
# Designed for live demonstration to Professor Eyadat — prints
# the rubric step label for each file.
# ============================================================
set -euo pipefail

DB_NAME="phase9_friendly_cars"
SQL_DIR="$(cd "$(dirname "$0")/../sql" && pwd)"
CLIENT="sudo mariadb"

run_phase () {
    local label="$1"
    local file="$2"

    echo ""
    echo "==========================================================="
    echo "  ${label}"
    echo "  file: ${file}"
    echo "==========================================================="
    ${CLIENT} -v -t -D "${DB_NAME}" < "${SQL_DIR}/${file}"
    echo ""
    echo "  ✔ ${label} completed."
}

echo "Friendly Cars Dealership — Phase 9 ORM Demo"
echo "Database: ${DB_NAME}"
echo "SQL dir:  ${SQL_DIR}"

# Ensure the parallel DB exists (idempotent — setup_mariadb.sh also covers this).
${CLIENT} -e "CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

run_phase "Phase 9 Step 9.2b — ORM schema (JSON address)"   "09a_orm_schema.sql"
run_phase "Phase 9 Step 9.2c — ORM seed data (5 per table)" "09b_orm_seed.sql"
run_phase "Phase 9 Step 9.2d — Five ORM queries"            "09c_orm_queries.sql"

echo ""
echo "==========================================================="
echo "  PHASE 9 DEMO COMPLETE"
echo "==========================================================="
echo ""
echo "Interactive session:"
echo "    sudo mariadb ${DB_NAME}"
echo ""
echo "Quick re-run of Q1 (JSON address extraction):"
${CLIENT} -t -D "${DB_NAME}" -e "SELECT customerName, JSON_UNQUOTE(JSON_EXTRACT(address, '\$.city')) AS city FROM Customer;"
