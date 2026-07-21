#!/usr/bin/env bash
# ============================================================
# test_triggers.sh  —  Phase 7 Step 7.2 BLOCK cases.
#
# The BLOCK tests can't live inline in 05_triggers_business.sql: each
# one is supposed to raise SQLSTATE 45000, which the mariadb client
# reports as a failure and (without -f) aborts the rest of the file.
# That is why they sit there commented out. Here each case runs in its
# own client invocation, and the test PASSES when the expected error
# text comes back — a raised error is the correct result.
#
# Run after run_demo.sh has loaded the schema, triggers and test rows
# (run_demo.sh calls this as its last phase).
#
# Usage:  bash scripts/test_triggers.sh
# ============================================================
set -uo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

fcd_ensure_server || exit 1

PASS=0
FAIL=0

# expect_block <label> <expected error substring> <sql>
expect_block () {
    local label="$1" expected="$2" sql="$3"
    local output
    output="$(db -D "${FCD_DB}" -e "${sql}" 2>&1)"
    local rc=$?

    if (( rc == 0 )); then
        echo "  ✘ FAIL  ${label}"
        echo "          statement succeeded; it should have been blocked."
        (( FAIL++ ))
    elif [[ "${output}" == *"${expected}"* ]]; then
        echo "  ✔ PASS  ${label}"
        echo "          $(echo "${output}" | tail -n 1)"
        (( PASS++ ))
    else
        echo "  ✘ FAIL  ${label}"
        echo "          expected to contain: ${expected}"
        echo "          got:                 ${output}"
        (( FAIL++ ))
    fi
}

# expect_ok <label> <sql>   — a positive control, so a database that
# rejects everything can't quietly "pass" the whole suite.
expect_ok () {
    local label="$1" sql="$2"
    local output
    output="$(db -D "${FCD_DB}" -e "${sql}" 2>&1)"
    if (( $? == 0 )); then
        echo "  ✔ PASS  ${label}"
        (( PASS++ ))
    else
        echo "  ✘ FAIL  ${label}"
        echo "          ${output}"
        (( FAIL++ ))
    fi
}

echo "Trigger BLOCK tests — database ${FCD_DB} (${FCD_MODE} mode)"
echo "-----------------------------------------------------------"

# --- trg_sale_before_insert ---------------------------------
expect_block "Test 2  Sale of an already-Sold vehicle (501)" \
    "SALE BLOCKED: This vehicle is not available for sale." \
    "INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
     VALUES (599, '2024-03-10', 25000, 'Completed', 0, 5000, '2024-03-10', 102, 202, 501);"

# Vehicle 304 is still 'Available', so the trigger gets past its
# availability check and reaches the price check we are testing.
expect_block "Test 3  Sale with purchasePrice = 0" \
    "SALE BLOCKED: purchasePrice must be greater than zero." \
    "INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
     VALUES (598, '2024-03-10', 0, 'Completed', 0, 0, '2024-03-10', 103, 203, 304);"

expect_block "Test 3b Sale referencing a vehicle that does not exist" \
    "SALE BLOCKED: vehicleID does not exist." \
    "INSERT INTO Sale (receiptNumber, purchaseDate, purchasePrice, saleStatus, commissionAmount, downPayment, transactionDate, customerID, salespersonID, vehicleID)
     VALUES (597, '2024-03-10', 25000, 'Completed', 0, 5000, '2024-03-10', 103, 203, 9999);"

# --- trg_financing_before_insert ----------------------------
# Sale 502 exists with purchasePrice 27000 and has no Financing row yet,
# so this hits the trigger's amount check rather than the UNIQUE index.
expect_block "Test 5  Financing greater than purchasePrice (sale 502)" \
    "FINANCING BLOCKED: financingAmount cannot exceed purchasePrice." \
    "INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber)
     VALUES (40000, 'Approved', 700, 60, 4.00, 502);"

expect_block "Test 5b Financing against a non-existent receipt" \
    "FINANCING BLOCKED: receiptNumber does not match any Sale." \
    "INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber)
     VALUES (10000, 'Approved', 250, 60, 4.00, 9999);"

expect_block "Test 5c Financing with a 30% interest rate" \
    "FINANCING BLOCKED: interestRate must be between 0.00 and 25.00." \
    "INSERT INTO Financing (financingAmount, approvalStatus, monthlyPayment, loanTerm, interestRate, receiptNumber)
     VALUES (10000, 'Approved', 250, 60, 30.00, 502);"

# --- trg_survey_before_insert -------------------------------
expect_block "Test 7  Survey on a sale that is not Completed (502)" \
    "SURVEY BLOCKED: Survey requires saleStatus = Completed." \
    "INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber)
     VALUES (902, 4, 'Too early to survey.', '2024-03-08', 104, 502);"

expect_block "Test 7b Survey against a non-existent receipt" \
    "SURVEY BLOCKED: receiptNumber does not match any Sale." \
    "INSERT INTO Survey (surveyID, customerRating, comments, dateSent, customerID, receiptNumber)
     VALUES (903, 4, 'No such sale.', '2024-03-08', 104, 9999);"

# --- schema-level CHECK constraints -------------------------
expect_block "Test 8  Vehicle with an invalid availabilityStatus" \
    "CONSTRAINT" \
    "UPDATE Vehicle SET availabilityStatus = 'Teleported' WHERE vehicleID = 503;"

# --- positive control ---------------------------------------
expect_ok "Control Valid SELECT still works" \
    "SELECT COUNT(*) FROM Sale;"

echo "-----------------------------------------------------------"
echo "  ${PASS} passed, ${FAIL} failed"
(( FAIL == 0 ))
