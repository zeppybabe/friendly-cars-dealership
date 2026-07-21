# shellcheck shell=bash
# ============================================================
# lib_db.sh  —  Shared connection resolution for every runner.
#
# Sourced (not executed) by setup_mariadb.sh, run_demo.sh,
# reset_demo.sh, run_phase9_demo.sh, reset_phase9.sh,
# test_triggers.sh, verify_demo.sh.
#
# Two modes:
#   system  — distro MariaDB reached with `sudo mariadb` (Ubuntu lab box).
#   local   — project-private server under .localdb/, no sudo and no
#             system install required. Binaries come from nix.
#
# Force one with FCD_MODE=system or FCD_MODE=local; otherwise the mode
# is auto-detected (see fcd_detect_mode below).
# ============================================================

FCD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FCD_SQL_DIR="${FCD_ROOT}/sql"
FCD_LOCAL_DIR="${FCD_ROOT}/.localdb"
FCD_SOCKET="${FCD_LOCAL_DIR}/mysql.sock"
FCD_DB="${FCD_DB:-friendly_cars}"
FCD_DB9="${FCD_DB9:-phase9_friendly_cars}"

# ------------------------------------------------------------
# Local-mode binaries.
#
# Resolution order: an explicit FCD_BINDIR, the path recorded by a
# previous `localdb.sh install`, a mariadbd already on PATH, then nix.
# The nix build is what makes this work on a machine with no MariaDB
# package and no sudo — it drops a server in the store and we run it
# out of a project-local datadir.
# ------------------------------------------------------------
fcd_local_bindir () {
    if [[ -n "${FCD_BINDIR:-}" ]]; then
        echo "${FCD_BINDIR}"; return 0
    fi
    if [[ -f "${FCD_LOCAL_DIR}/paths.env" ]]; then
        # shellcheck disable=SC1091
        source "${FCD_LOCAL_DIR}/paths.env"
        if [[ -x "${FCD_BINDIR:-}/mariadbd" ]]; then
            echo "${FCD_BINDIR}"; return 0
        fi
    fi
    if command -v mariadbd >/dev/null 2>&1; then
        dirname "$(command -v mariadbd)"; return 0
    fi
    if command -v nix >/dev/null 2>&1; then
        echo "==> Fetching MariaDB via nix (first run only, a few minutes)..." >&2
        local store
        store="$(nix build --no-link --print-out-paths 'nixpkgs#mariadb' 2>/dev/null | grep -v -- '-man$' | head -n 1)"
        if [[ -x "${store}/bin/mariadbd" ]]; then
            mkdir -p "${FCD_LOCAL_DIR}"
            echo "FCD_BINDIR=${store}/bin" > "${FCD_LOCAL_DIR}/paths.env"
            echo "${store}/bin"; return 0
        fi
    fi
    echo "ERROR: no MariaDB binaries found. Install MariaDB, or install nix" >&2
    echo "       (https://nixos.org/download) so local mode can fetch it." >&2
    return 1
}

# ------------------------------------------------------------
# Mode detection.
#
# A datadir that already exists wins — once you've set up local mode
# that is the demo box's database, even if MariaDB is later installed
# system-wide. Otherwise prefer a system server we can actually reach:
# `sudo -n` proves sudo works without an interactive password prompt,
# which is what the runners need since they pipe SQL on stdin.
# ------------------------------------------------------------
fcd_detect_mode () {
    if [[ -n "${FCD_MODE:-}" ]]; then
        echo "${FCD_MODE}"; return 0
    fi
    if [[ -d "${FCD_LOCAL_DIR}/data" ]]; then
        echo "local"; return 0
    fi
    if command -v mariadb >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
        echo "system"; return 0
    fi
    echo "local"
}

FCD_MODE="$(fcd_detect_mode)"

# ------------------------------------------------------------
# Local server lifecycle
# ------------------------------------------------------------
fcd_local_running () {
    [[ -S "${FCD_SOCKET}" ]] && \
    [[ -f "${FCD_LOCAL_DIR}/mysqld.pid" ]] && \
    kill -0 "$(cat "${FCD_LOCAL_DIR}/mysqld.pid")" 2>/dev/null
}

fcd_local_init () {
    local bindir; bindir="$(fcd_local_bindir)" || return 1
    [[ -d "${FCD_LOCAL_DIR}/data" ]] && return 0

    echo "==> Initializing project-local MariaDB datadir (${FCD_LOCAL_DIR}/data)..."
    mkdir -p "${FCD_LOCAL_DIR}"
    # normal (not socket) root auth: the datadir is owned by the demo user
    # and the server only listens on a project-local socket, so root with
    # an empty password never leaves this directory.
    "${bindir}/mariadb-install-db" \
        --auth-root-authentication-method=normal \
        --datadir="${FCD_LOCAL_DIR}/data" \
        --basedir="$(dirname "${bindir}")" \
        --user="$(id -un)" > "${FCD_LOCAL_DIR}/install.log" 2>&1 || {
            echo "ERROR: mariadb-install-db failed — see ${FCD_LOCAL_DIR}/install.log" >&2
            tail -n 20 "${FCD_LOCAL_DIR}/install.log" >&2
            return 1
        }
}

fcd_local_start () {
    fcd_local_running && return 0
    local bindir; bindir="$(fcd_local_bindir)" || return 1
    fcd_local_init || return 1

    echo "==> Starting project-local MariaDB..."
    rm -f "${FCD_SOCKET}"
    nohup "${bindir}/mariadbd" \
        --no-defaults \
        --datadir="${FCD_LOCAL_DIR}/data" \
        --socket="${FCD_SOCKET}" \
        --pid-file="${FCD_LOCAL_DIR}/mysqld.pid" \
        --skip-networking \
        --log-error="${FCD_LOCAL_DIR}/error.log" >/dev/null 2>&1 &

    local i
    for i in $(seq 1 60); do
        [[ -S "${FCD_SOCKET}" ]] && break
        sleep 0.5
    done
    if [[ ! -S "${FCD_SOCKET}" ]]; then
        echo "ERROR: server did not come up — see ${FCD_LOCAL_DIR}/error.log" >&2
        tail -n 20 "${FCD_LOCAL_DIR}/error.log" >&2
        return 1
    fi
    echo "    Up on ${FCD_SOCKET}"
}

fcd_local_stop () {
    if [[ -f "${FCD_LOCAL_DIR}/mysqld.pid" ]]; then
        local pid; pid="$(cat "${FCD_LOCAL_DIR}/mysqld.pid")"
        if kill -0 "${pid}" 2>/dev/null; then
            echo "==> Stopping project-local MariaDB (pid ${pid})..."
            kill "${pid}"
            local i
            for i in $(seq 1 60); do
                kill -0 "${pid}" 2>/dev/null || break
                sleep 0.5
            done
        fi
    fi
    rm -f "${FCD_SOCKET}"
}

# ------------------------------------------------------------
# The client entry point every runner uses.
#   db <mariadb args...>
# Reads stdin, so `db -D friendly_cars < file.sql` works in both modes.
# ------------------------------------------------------------
fcd_ensure_server () {
    if [[ "${FCD_MODE}" == "local" ]]; then
        fcd_local_start
    fi
}

db () {
    if [[ "${FCD_MODE}" == "local" ]]; then
        local bindir; bindir="$(fcd_local_bindir)" || return 1
        "${bindir}/mariadb" --socket="${FCD_SOCKET}" -u root "$@"
    else
        sudo mariadb "$@"
    fi
}

fcd_client_hint () {
    if [[ "${FCD_MODE}" == "local" ]]; then
        echo "${FCD_ROOT}/scripts/localdb.sh cli"
    else
        echo "sudo mariadb"
    fi
}

fcd_banner () {
    echo "Mode:     ${FCD_MODE}$([[ ${FCD_MODE} == local ]] && echo '  (project-local server, no sudo)')"
}
