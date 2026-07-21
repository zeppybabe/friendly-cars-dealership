#!/usr/bin/env bash
# ============================================================
# verify_demo.sh  —  End-to-end proof that the demo works.
#
# Runs both tracks from a clean load, then asserts the things a
# viewer is actually going to look at: tables populated, all four
# views returning rows, the seven Phase 6 queries executing, every
# audit trigger having captured at least one change, the trigger
# BLOCK cases raising, and the Phase 10 fragments reconstructing.
#
# Run this before recording. Exit code 0 means the demo is safe.
#
# Usage:  bash scripts/verify_demo.sh
# ============================================================
set -uo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

fcd_ensure_server || exit 1

PASS=0
FAIL=0
LOG="${FCD_ROOT}/.localdb/verify.log"
mkdir -p "$(dirname "${LOG}")"
: > "${LOG}"

ok ()   { echo "  ✔ $1"; (( PASS++ )); }
bad ()  { echo "  ✘ $1"; [[ -n "${2:-}" ]] && echo "        $2"; (( FAIL++ )); }

# scalar <db> <sql>  — one value, no headers
scalar () { db -N -B -D "$1" -e "$2" 2>>"${LOG}"; }

# expect_eq <label> <db> <sql> <expected>
expect_eq () {
    local got; got="$(scalar "$2" "$3")"
    if [[ "${got}" == "$4" ]]; then ok "$1"; else bad "$1" "expected '$4', got '${got}'"; fi
}

# expect_ge <label> <db> <sql> <min>
expect_ge () {
    local got; got="$(scalar "$2" "$3")"
    if [[ "${got}" =~ ^-?[0-9]+$ ]] && (( got >= $4 )); then ok "$1 (${got})"
    else bad "$1" "expected >= $4, got '${got}'"; fi
}

echo "==========================================================="
echo "  Friendly Cars — demo verification"
echo "==========================================================="
fcd_banner
echo "  Server:   $(scalar "" 'SELECT VERSION();')"
echo "  Full run log: ${LOG}"
echo ""

# ------------------------------------------------------------
echo "[1/6] Clean full run of the relational track"
if bash "${FCD_ROOT}/scripts/run_demo.sh" --quiet >>"${LOG}" 2>&1; then
    ok "run_demo.sh completed with no failing phase"
else
    bad "run_demo.sh reported a failing phase" "see ${LOG}"
fi

# ------------------------------------------------------------
echo ""
echo "[2/6] Schema + seed data"
expect_eq "7 business tables + Branch present" "${FCD_DB}" \
    "SELECT COUNT(*) FROM information_schema.tables
      WHERE table_schema='${FCD_DB}' AND table_type='BASE TABLE'
        AND table_name IN ('Customer','Salesperson','Vehicle','Sale','Financing','TradeIn','Survey','Branch');" "8"
expect_eq "5 seeded customers"     "${FCD_DB}" "SELECT COUNT(*) FROM Customer;" "5"
expect_eq "5 seeded salespersons"  "${FCD_DB}" "SELECT COUNT(*) FROM Salesperson;" "5"
expect_ge "Sales loaded (5 seed + trigger tests)" "${FCD_DB}" "SELECT COUNT(*) FROM Sale;" "6"
expect_eq "8 triggers on the business tables" "${FCD_DB}" \
    "SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='${FCD_DB}'
      AND trigger_name IN ('trg_sale_before_insert','trg_sale_after_insert',
          'trg_financing_before_insert','trg_survey_before_insert',
          'CustomerAuditTrail','SalesPersonAuditTrail','VehicleAuditTrail','VehiclePriceAuditTrail');" "8"

# ------------------------------------------------------------
echo ""
echo "[3/6] Views (Phase 8 Steps 8.1/8.2)"
for v in Customer_Public_View Available_Vehicles_View v_SalesSummary v_SaleFinancialReconciliation; do
    expect_ge "${v} returns rows" "${FCD_DB}" "SELECT COUNT(*) FROM ${v};" "1"
done
expect_ge "Reconciliation view balances at least one deal to 0.00" "${FCD_DB}" \
    "SELECT COUNT(*) FROM v_SaleFinancialReconciliation WHERE Balance_Discrepancy = 0;" "1"

# ------------------------------------------------------------
echo ""
echo "[4/6] Phase 6 Step 6.7 queries (aggregates)"
if db -D "${FCD_DB}" < "${FCD_SQL_DIR}/08_queries.sql" >>"${LOG}" 2>&1; then
    ok "all 7 non-routine queries executed"
else
    bad "08_queries.sql raised an error" "see ${LOG}"
fi
expect_ge "commission aggregate returns salespersons" "${FCD_DB}" \
    "SELECT COUNT(*) FROM (SELECT sp.salespersonID FROM Sale s JOIN Salesperson sp
       ON s.salespersonID = sp.salespersonID WHERE s.saleStatus='Completed'
       GROUP BY sp.salespersonID) g;" "1"
expect_ge "average completed sale price computed" "${FCD_DB}" \
    "SELECT ROUND(AVG(purchasePrice)) FROM Sale WHERE saleStatus='Completed';" "1"

# ------------------------------------------------------------
echo ""
echo "[5/6] Audit trail (Phase 8 Step 8.3)"
for t in CustomerAudit SalesPersonAudit VehicleAudit VehiclePriceAudit \
         SaleAudit SurveyAudit TradeInAudit FinancingAudit Vehicle_Status_Audit; do
    expect_ge "${t} captured a change" "${FCD_DB}" "SELECT COUNT(*) FROM ${t};" "1"
done
expect_ge "audit rows record who made the change" "${FCD_DB}" \
    "SELECT COUNT(*) FROM CustomerAudit WHERE updatedBy IS NOT NULL AND updatedBy <> '';" "1"

# ------------------------------------------------------------
echo ""
echo "[6/6] Phase 10 fragmentation + Phase 9 ORM track"
expect_eq "Vehicle fragments reconstruct to the global table" "${FCD_DB}" \
    "SELECT (SELECT COUNT(*) FROM Vehicle_Global_Reconstructed) = (SELECT COUNT(*) FROM Vehicle WHERE branchID IS NOT NULL);" "1"
expect_eq "Sale fragments reconstruct to the global table" "${FCD_DB}" \
    "SELECT (SELECT COUNT(*) FROM Sale_Global_Reconstructed) = (SELECT COUNT(*) FROM Sale WHERE branchID IS NOT NULL);" "1"
expect_eq "fragments are disjoint (no vehicle in two branches)" "${FCD_DB}" \
    "SELECT COUNT(*) FROM (SELECT vehicleID FROM Vehicle_Global_Reconstructed
       GROUP BY vehicleID HAVING COUNT(*) > 1) d;" "0"

if bash "${FCD_ROOT}/scripts/run_phase9_demo.sh" --quiet >>"${LOG}" 2>&1; then
    ok "run_phase9_demo.sh completed with no failing phase"
else
    bad "run_phase9_demo.sh reported a failing phase" "see ${LOG}"
fi
expect_ge "ORM JSON address extraction returns cities" "${FCD_DB9}" \
    "SELECT COUNT(*) FROM Customer WHERE JSON_UNQUOTE(JSON_EXTRACT(address,'\$.city')) IS NOT NULL;" "1"

# ------------------------------------------------------------
echo ""
echo "==========================================================="
echo "  ${PASS} checks passed, ${FAIL} failed"
if (( FAIL == 0 )); then
    echo "  READY TO RECORD."
else
    echo "  NOT READY — fix the failures above (details in ${LOG})."
fi
echo "==========================================================="
(( FAIL == 0 ))
