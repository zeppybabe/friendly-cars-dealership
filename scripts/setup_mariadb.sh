#!/usr/bin/env bash
# ============================================================
# setup_mariadb.sh  —  Bring up a MariaDB the demo can use,
#                      assert the version, create both demo DBs.
#
# Works two ways (see scripts/lib_db.sh):
#   system mode — distro MariaDB + passwordless sudo (Ubuntu lab box).
#   local  mode — project-private server under .localdb/, binaries from
#                 nix. No root, no apt, no systemd. This is the fallback
#                 when the machine has no MariaDB package installed.
#
# Force a mode with FCD_MODE=system or FCD_MODE=local.
# Usage:  bash scripts/setup_mariadb.sh
# ============================================================
set -euo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

MIN_MARIADB_MAJOR=10
MIN_MARIADB_MINOR=4

echo "==> Setup mode: ${FCD_MODE}"

# ------------------------------------------------------------
# 1. Server availability
# ------------------------------------------------------------
if [[ "${FCD_MODE}" == "system" ]]; then
    if ! command -v mariadb >/dev/null 2>&1 && ! command -v mysql >/dev/null 2>&1; then
        echo "==> Installing MariaDB server + client..."
        sudo apt update
        sudo apt install -y mariadb-server mariadb-client
    else
        echo "    MariaDB/MySQL client already installed."
    fi
    echo "==> Ensuring MariaDB service is running..."
    sudo systemctl enable --now mariadb || sudo systemctl enable --now mysql
else
    echo "==> Using the project-local server (no sudo required)."
    fcd_local_start
fi

# ------------------------------------------------------------
# 2. MariaDB version assertion (>= 10.4)
#    Phase 10 uses ADD COLUMN IF NOT EXISTS (10.3+) and Phase 9
#    uses JSON_EXTRACT/JSON_UNQUOTE (10.2+). 10.4 is the floor
#    we test against; anything older is a silent-breakage risk.
# ------------------------------------------------------------
echo "==> Asserting MariaDB version >= ${MIN_MARIADB_MAJOR}.${MIN_MARIADB_MINOR}..."
MARIADB_VERSION="$(db -N -B -e "SELECT VERSION();" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)"
if [[ -z "${MARIADB_VERSION}" ]]; then
    echo "    ERROR: could not read the server version." >&2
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
# 3. Diagram toolchain (optional — never blocks the demo)
# ------------------------------------------------------------
echo "==> Checking diagram toolchain (optional)..."
MISSING=()
command -v plantuml >/dev/null 2>&1 || MISSING+=("plantuml")
command -v dot      >/dev/null 2>&1 || MISSING+=("graphviz")
command -v java     >/dev/null 2>&1 || MISSING+=("default-jre")
if (( ${#MISSING[@]} > 0 )); then
    if [[ "${FCD_MODE}" == "system" ]]; then
        echo "    Installing: ${MISSING[*]}"
        sudo apt update
        sudo apt install -y "${MISSING[@]}"
    else
        echo "    Not installed: ${MISSING[*]}"
        echo "    Diagrams are not part of the SQL demo. To render them:"
        echo "        nix shell nixpkgs#plantuml nixpkgs#graphviz -c plantuml -tpng diagrams/*.plantuml"
    fi
else
    echo "    plantuml + graphviz + java already installed."
fi

# ------------------------------------------------------------
# 4. Databases
# ------------------------------------------------------------
echo "==> Creating database '${FCD_DB}' (if not exists)..."
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

echo "==> Creating Phase 9 ORM database '${FCD_DB9}' (if not exists)..."
db -e "CREATE DATABASE IF NOT EXISTS ${FCD_DB9} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"

echo "==> Verifying..."
db -t -e "SHOW DATABASES LIKE '${FCD_DB}';"
db -t -e "SHOW DATABASES LIKE '${FCD_DB9}';"

cat <<EOF

========================================================
Setup complete (${FCD_MODE} mode).

Relational track (Phases 6-8 + Phase 10):
    bash scripts/run_demo.sh
    bash scripts/reset_demo.sh

Phase 9 ORM track (separate database):
    bash scripts/run_phase9_demo.sh
    bash scripts/reset_phase9.sh

Prove it all works before the camera rolls:
    bash scripts/verify_demo.sh

Interactive session:
    $(fcd_client_hint) ${FCD_DB}
========================================================
EOF
