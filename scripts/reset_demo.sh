#!/usr/bin/env bash
# ============================================================
# reset_demo.sh  —  Drop every table/trigger/view in friendly_cars.
#                   Safe to run before re-demoing.
# ============================================================
set -euo pipefail

DB_NAME="friendly_cars"
SQL_DIR="$(cd "$(dirname "$0")/../sql" && pwd)"

echo "==> Resetting database '${DB_NAME}'..."
sudo mariadb -D "${DB_NAME}" < "${SQL_DIR}/00_reset.sql"
echo "    Done. Database is clean."
