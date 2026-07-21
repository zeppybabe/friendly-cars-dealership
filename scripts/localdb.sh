#!/usr/bin/env bash
# ============================================================
# localdb.sh  —  Control the project-local MariaDB server.
#
# For machines with no MariaDB package and no passwordless sudo:
# the server binaries come from nix, the datadir lives in .localdb/,
# and the only listener is a unix socket inside this repo.
#
# Usage:
#   scripts/localdb.sh start | stop | status | cli [db] | destroy
# ============================================================
set -euo pipefail

# shellcheck source=lib_db.sh
source "$(dirname "$0")/lib_db.sh"

FCD_MODE=local

cmd="${1:-status}"

case "${cmd}" in
    start)
        fcd_local_start
        db -e "SELECT VERSION() AS mariadb_version;"
        ;;
    stop)
        fcd_local_stop
        echo "    Stopped."
        ;;
    status)
        if fcd_local_running; then
            echo "running — socket ${FCD_SOCKET}"
            db -t -e "SELECT VERSION() AS mariadb_version; SHOW DATABASES;"
        else
            echo "stopped"
            [[ -d "${FCD_LOCAL_DIR}/data" ]] && echo "datadir present: ${FCD_LOCAL_DIR}/data"
            exit 1
        fi
        ;;
    cli)
        fcd_local_start
        db -t "${2:-${FCD_DB}}"
        ;;
    destroy)
        fcd_local_stop
        echo "==> Removing ${FCD_LOCAL_DIR}/data ..."
        rm -rf "${FCD_LOCAL_DIR}/data" "${FCD_LOCAL_DIR}"/*.log "${FCD_LOCAL_DIR}/mysqld.pid"
        echo "    Gone. Re-create with: scripts/setup_mariadb.sh"
        ;;
    *)
        echo "usage: $0 {start|stop|status|cli [db]|destroy}" >&2
        exit 2
        ;;
esac
