#!/usr/bin/env bash
# ============================================================
# reset_phase9.sh  —  Drop every Phase 9 ORM table.
#                     Safe to run before re-demoing.
# ============================================================
set -euo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

fcd_ensure_server

echo "==> Resetting database '${FCD_DB9}' (${FCD_MODE} mode)..."
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB9} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
db -D "${FCD_DB9}" -e "
    DROP TABLE IF EXISTS Survey;
    DROP TABLE IF EXISTS TradeIn;
    DROP TABLE IF EXISTS Financing;
    DROP TABLE IF EXISTS Sale;
    DROP TABLE IF EXISTS Vehicle;
    DROP TABLE IF EXISTS Salesperson;
    DROP TABLE IF EXISTS Customer;
"
echo "    Done. Phase 9 database is clean."
