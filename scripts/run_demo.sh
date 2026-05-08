#!/usr/bin/env bash
# ============================================================
# run_demo.sh  —  Execute every phase SQL file with visible
#                 section headers and command status per phase.
#
# Designed for live demonstration to Professor Eyadat.
# Each phase prints its rubric step label, then the statements
# execute and MariaDB prints the success/error status inline.
# ============================================================
set -euo pipefail

DB_NAME="friendly_cars"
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
    # -v: echo each statement   -t: tabular output   -D: database
    ${CLIENT} -v -t -D "${DB_NAME}" < "${SQL_DIR}/${file}"
    echo ""
    echo "  ✔ ${label} completed."
}

echo "Friendly Cars Dealership — Phase 1-9 Demo"
echo "Database: ${DB_NAME}"
echo "SQL dir:  ${SQL_DIR}"

run_phase "Phase 6 — Reset (teardown)"                 "00_reset.sql"
run_phase "Phase 6 Step 6.4 — Schema DDL"              "01_schema.sql"
run_phase "Phase 6 Step 6.5 — Foreign-key indexes"     "02_indexes.sql"
run_phase "Phase 6 Step 6.6 — Seed records"            "03_seed_data.sql"
run_phase "Phase 7/8 — Audit tables"                   "04_audit_tables.sql"
run_phase "Phase 7 Step 7.1/7.2 — Business triggers"   "05_triggers_business.sql"
run_phase "Phase 8 Step 8.3 — Audit triggers"          "06_triggers_audit.sql"
run_phase "Phase 8 Steps 8.1/8.2 — Views"              "07_views.sql"
run_phase "Phase 6 Step 6.7 — Non-routine queries"     "08_queries.sql"
run_phase "Phase 10.X — Fragmentation scheme"          "10_fragmentation.sql"

echo ""
echo "==========================================================="
echo "  DEMO COMPLETE"
echo "==========================================================="
echo ""
echo "Interactive session:"
echo "    sudo mariadb ${DB_NAME}"
echo ""
echo "Quick sanity check:"
${CLIENT} -t -D "${DB_NAME}" -e "SELECT * FROM v_SaleFinancialReconciliation;"
