#!/usr/bin/env bash
# ============================================================
# setup_mariadb.sh  —  Install MariaDB + diagram toolchain,
#                      assert version, create both demo DBs.
#
# Target: Ubuntu 22.04 / 24.04
# Usage:  bash setup_mariadb.sh
# ============================================================
set -euo pipefail

DB_NAME="friendly_cars"
MIN_MARIADB_MAJOR=10
MIN_MARIADB_MINOR=4

# ------------------------------------------------------------
# 1. MariaDB install (idempotent)
# ------------------------------------------------------------
echo "==> Checking for MariaDB..."
if ! command -v mariadb >/dev/null 2>&1 && ! command -v mysql >/dev/null 2>&1; then
    echo "==> Installing MariaDB server + client..."
    sudo apt update
    sudo apt install -y mariadb-server mariadb-client
else
    echo "    MariaDB/MySQL client already installed."
fi

# ------------------------------------------------------------
# 2. MariaDB version assertion (>= 10.4)
#    Phase 10 uses ADD COLUMN IF NOT EXISTS (10.3+) and Phase 9
#    uses JSON_EXTRACT/JSON_UNQUOTE (10.2+). 10.4 is the floor
#    we test against; anything older is a silent-breakage risk.
# ------------------------------------------------------------
echo "==> Asserting MariaDB version >= ${MIN_MARIADB_MAJOR}.${MIN_MARIADB_MINOR}..."
MARIADB_VERSION_LINE="$(mariadb --version 2>/dev/null || mysql --version)"
# Extract the first X.Y from the version line (works for both
# "mariadb  Ver 15.1 Distrib 10.6.18-MariaDB ..." and the older
# "mysql  Ver 15.1 Distrib 10.6.18-MariaDB ..." formats).
MARIADB_VERSION="$(echo "${MARIADB_VERSION_LINE}" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)"
if [[ -z "${MARIADB_VERSION}" ]]; then
    echo "    ERROR: could not parse MariaDB version from: ${MARIADB_VERSION_LINE}" >&2
    exit 1
fi
MAJOR="$(echo "${MARIADB_VERSION}" | cut -d. -f1)"
MINOR="$(echo "${MARIADB_VERSION}" | cut -d. -f2)"
if (( MAJOR < MIN_MARIADB_MAJOR )) || \
   (( MAJOR == MIN_MARIADB_MAJOR && MINOR < MIN_MARIADB_MINOR )); then
    echo "    ERROR: MariaDB ${MARIADB_VERSION} is below the required ${MIN_MARIADB_MAJOR}.${MIN_MARIADB_MINOR}." >&2
    echo "    Phase 9 SQL needs JSON path operators (10.2+); Phase 10 SQL needs" >&2
    echo "    ADD COLUMN IF NOT EXISTS (10.3+). Upgrade before running the demo." >&2
    exit 1
fi
echo "    OK — MariaDB ${MARIADB_VERSION}"

# ------------------------------------------------------------
# 3. Diagram toolchain (PlantUML + Graphviz + JRE for SchemaSpy)
#    Idempotent — `command -v` guards each install. SchemaSpy
#    itself is a Java jar download per assets/docs/DIAGRAM_GUIDE.md.
# ------------------------------------------------------------
echo "==> Checking diagram toolchain..."
NEED_APT_UPDATE=false
NEED_INSTALL=()
if ! command -v plantuml >/dev/null 2>&1; then
    NEED_INSTALL+=("plantuml")
fi
if ! command -v dot >/dev/null 2>&1; then
    NEED_INSTALL+=("graphviz")
fi
if ! command -v java >/dev/null 2>&1; then
    NEED_INSTALL+=("default-jre")
fi
if (( ${#NEED_INSTALL[@]} > 0 )); then
    echo "    Installing: ${NEED_INSTALL[*]}"
    sudo apt update
    sudo apt install -y "${NEED_INSTALL[@]}"
else
    echo "    plantuml + graphviz + java already installed."
fi
echo "    (SchemaSpy jar download is a separate step — see assets/docs/DIAGRAM_GUIDE.md)"

# ------------------------------------------------------------
# 4. Service + databases
# ------------------------------------------------------------
echo "==> Ensuring MariaDB service is running..."
sudo systemctl enable --now mariadb || sudo systemctl enable --now mysql

echo "==> Creating database '${DB_NAME}' (if not exists)..."
sudo mariadb -e "CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

echo "==> Creating Phase 9 ORM database 'phase9_${DB_NAME}' (if not exists)..."
sudo mariadb -e "CREATE DATABASE IF NOT EXISTS phase9_${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

echo "==> Verifying..."
sudo mariadb -e "SHOW DATABASES LIKE '${DB_NAME}';"
sudo mariadb -e "SHOW DATABASES LIKE 'phase9_${DB_NAME}';"

cat <<EOF

========================================================
Setup complete.

Relational track (Phases 6-8 + Phase 10):
    bash $(dirname "$0")/run_demo.sh
    bash $(dirname "$0")/reset_demo.sh

Phase 9 ORM track (separate database):
    bash $(dirname "$0")/run_phase9_demo.sh
    bash $(dirname "$0")/reset_phase9.sh

Diagram regeneration (after editing assets/diagrams/*.plantuml):
    cd $(dirname "$0")/../diagrams && plantuml -tpng *.plantuml
========================================================
EOF
