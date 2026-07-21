#!/usr/bin/env bash
# ============================================================
# reset_demo.sh  —  Drop every table/trigger/view in friendly_cars.
#                   Safe to run before re-demoing.
# ============================================================
set -euo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

fcd_ensure_server

echo "==> Resetting database '${FCD_DB}' (${FCD_MODE} mode)..."
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
db -D "${FCD_DB}" < "${FCD_SQL_DIR}/00_reset.sql"
echo "    Done. Database is clean."
