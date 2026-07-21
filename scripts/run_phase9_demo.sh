#!/usr/bin/env bash
# ============================================================
# run_phase9_demo.sh  —  Phase 9 ORM track runner
#
# Executes 09a → 09b → 09c against the parallel `phase9_friendly_cars`
# database. Kept separate from run_demo.sh because the Phase 9
# Customer table uses a JSON address column, which is incompatible
# with the relational track's customerAddress VARCHAR.
#
# Designed for live demonstration to Professor Eyadat — prints
# the rubric step label for each file.
#
# Options:  --pause   wait for Enter between phases
#           --quiet   don't echo each statement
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
    if db ${VERBOSE} -t -D "${FCD_DB9}" < "${FCD_SQL_DIR}/${file}"; then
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

echo "Friendly Cars Dealership — Phase 9 ORM Demo"
echo "Database: ${FCD_DB9}"
echo "SQL dir:  ${FCD_SQL_DIR}"
fcd_banner

fcd_ensure_server || exit 1
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB9} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;" || exit 1

run_phase "Phase 9 Step 9.2b — ORM schema (JSON address)"   "09a_orm_schema.sql"
run_phase "Phase 9 Step 9.2c — ORM seed data (5 per table)" "09b_orm_seed.sql"
run_phase "Phase 9 Step 9.2d — Five ORM queries"            "09c_orm_queries.sql"

echo ""
echo "==========================================================="
if (( ${#FAILED[@]} == 0 )); then
    echo "  PHASE 9 DEMO COMPLETE — every phase succeeded"
else
    echo "  PHASE 9 DEMO COMPLETE WITH ${#FAILED[@]} FAILING PHASE(S):"
    printf '    - %s\n' "${FAILED[@]}"
fi
echo "==========================================================="
echo ""
echo "Interactive session:"
echo "    $(fcd_client_hint) ${FCD_DB9}"
echo ""
echo "Quick re-run of Q1 (JSON address extraction):"
db -t -D "${FCD_DB9}" -e "SELECT customerName, JSON_UNQUOTE(JSON_EXTRACT(address, '\$.city')) AS city FROM Customer;"

(( ${#FAILED[@]} == 0 ))
