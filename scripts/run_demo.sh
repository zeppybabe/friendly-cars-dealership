#!/usr/bin/env bash
# ============================================================
# run_demo.sh  —  Execute every phase SQL file with visible
#                 section headers and command status per phase.
#
# Designed for live demonstration to Professor Eyadat.
# Each phase prints its rubric step label, then the statements
# execute and MariaDB prints the success/error status inline.
#
# Options:
#   --pause     wait for Enter between phases (good for narrating
#               on camera; without it the whole run streams past)
#   --quiet     don't echo each statement (-v off)
#
# A failing phase no longer kills the run: every phase is attempted,
# failures are collected, and the summary at the end reports them.
# The script exits non-zero if anything failed, so it is still safe
# to use as a check.
# ============================================================
set -uo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

PAUSE=false
VERBOSE="-v"
for arg in "$@"; do
    case "${arg}" in
        --pause) PAUSE=true ;;
        --quiet) VERBOSE="" ;;
        *) echo "usage: $0 [--pause] [--quiet]" >&2; exit 2 ;;
    esac
done

FAILED=()

run_phase () {
    local label="$1"
    local file="$2"

    echo ""
    echo "==========================================================="
    echo "  ${label}"
    echo "  file: ${file}"
    echo "==========================================================="
    # -v: echo each statement   -t: tabular output   -D: database
    if db ${VERBOSE} -t -D "${FCD_DB}" < "${FCD_SQL_DIR}/${file}"; then
        echo ""
        echo "  ✔ ${label} completed."
    else
        echo ""
        echo "  ✘ ${label} FAILED (see the error above)."
        FAILED+=("${label} [${file}]")
    fi

    if [[ "${PAUSE}" == true ]]; then
        read -r -p "  -- Enter for the next phase -- " _
    fi
}

echo "Friendly Cars Dealership — Phase 6-10 Demo"
echo "Database: ${FCD_DB}"
echo "SQL dir:  ${FCD_SQL_DIR}"
fcd_banner

fcd_ensure_server || exit 1
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" || exit 1

run_phase "Phase 6 — Reset (teardown)"                 "00_reset.sql"
run_phase "Phase 6 Step 6.4 — Schema DDL"              "01_schema.sql"
run_phase "Phase 6 Step 6.5 — Foreign-key indexes"     "02_indexes.sql"
run_phase "Phase 6 Step 6.6 — Seed records"            "03_seed_data.sql"
run_phase "Phase 7/8 — Audit tables"                   "04_audit_tables.sql"
run_phase "Phase 7 Step 7.1/7.2 — Business triggers"   "05_triggers_business.sql"
run_phase "Phase 8 Step 8.3 — Audit triggers"          "06_triggers_audit.sql"
run_phase "Phase 8 Steps 8.1/8.2 — Views"              "07_views.sql"
run_phase "Phase 6 Step 6.7 — Non-routine queries"     "08_queries.sql"
run_phase "Phase 8 Step 8.3 — Audit-trail tests (all 8 triggers)" "08b_audit_trail_tests.sql"
run_phase "Phase 10.X — Fragmentation scheme"          "10_fragmentation.sql"

# The BLOCK cases live in their own runner: each one must raise
# SQLSTATE 45000, which is a *failure* to the mariadb client, so they
# can't be sourced inline like the phases above.
echo ""
echo "==========================================================="
echo "  Phase 7 Step 7.2 — Trigger BLOCK tests (negative cases)"
echo "==========================================================="
if bash "$(dirname "$0")/test_triggers.sh"; then
    echo "  ✔ Trigger BLOCK tests completed."
else
    echo "  ✘ Trigger BLOCK tests FAILED."
    FAILED+=("Trigger BLOCK tests [test_triggers.sh]")
fi

echo ""
echo "==========================================================="
if (( ${#FAILED[@]} == 0 )); then
    echo "  DEMO COMPLETE — every phase succeeded"
else
    echo "  DEMO COMPLETE WITH ${#FAILED[@]} FAILING PHASE(S):"
    printf '    - %s\n' "${FAILED[@]}"
fi
echo "==========================================================="
echo ""
echo "Interactive session:"
echo "    $(fcd_client_hint) ${FCD_DB}"
echo ""
echo "Quick sanity check — financial reconciliation view:"
db -t -D "${FCD_DB}" -e "SELECT * FROM v_SaleFinancialReconciliation;"

(( ${#FAILED[@]} == 0 ))
