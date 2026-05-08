#!/usr/bin/env bash
# ============================================================
# reset_phase9.sh  —  Drop every Phase 9 ORM table.
#                     Safe to run before re-demoing.
# ============================================================
set -euo pipefail

DB_NAME="phase9_friendly_cars"

echo "==> Resetting database '${DB_NAME}'..."
sudo mariadb -e "CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
sudo mariadb -D "${DB_NAME}" -e "
    DROP TABLE IF EXISTS Survey;
    DROP TABLE IF EXISTS TradeIn;
    DROP TABLE IF EXISTS Financing;
    DROP TABLE IF EXISTS Sale;
    DROP TABLE IF EXISTS Vehicle;
    DROP TABLE IF EXISTS Salesperson;
    DROP TABLE IF EXISTS Customer;
"
echo "    Done. Phase 9 database is clean."
