#!/bin/bash

# --- Library Functions ---

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/login-updater"
LAST_RUN_FILE="$STATE_DIR/last_run"
HISTORY_FILE="$STATE_DIR/history.log"
LOCK_FILE="$STATE_DIR/.lock"

load_config() {
    local env_file="$1"

    INTERVAL_DAYS=1
    NETWORK_TIMEOUT=60

    if [[ -f "$env_file" ]]; then
        # shellcheck source=/dev/null
        source "$env_file"
    fi

    if [[ ! "$INTERVAL_DAYS" =~ ^[1-9][0-9]*$ ]]; then
        echo "❌ Error: INTERVAL_DAYS must be a whole number of at least 1!" >&2
        return 1
    fi

    if [[ ! "$NETWORK_TIMEOUT" =~ ^(0|[1-9][0-9]*)$ ]]; then
        echo "❌ Error: NETWORK_TIMEOUT must be a whole number!" >&2
        return 1
    fi
}

# Holds the lock until the script exits
acquire_lock() {
    exec 9>"$LOCK_FILE"
    flock -n 9
}

log_history() {
    echo "$(date +"%Y-%m-%d %H:%M:%S") $1" >> "$HISTORY_FILE"
}

# Returns 0 if an update is due. A missing, unreadable or future date counts
# as due, so a broken file can never block updates for good.
is_update_due() {
    local last_date last_epoch today_epoch days

    [[ -f "$LAST_RUN_FILE" ]] || return 0
    read -r last_date _ < "$LAST_RUN_FILE"
    [[ "$last_date" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || return 0

    # Both dates are read as UTC so that clock changes don't shorten a day
    last_epoch=$(date -u -d "$last_date" +%s 2>/dev/null) || return 0
    today_epoch=$(date -u -d "$(date +%Y-%m-%d)" +%s)
    days=$(( (today_epoch - last_epoch) / 86400 ))

    (( days < 0 || days >= INTERVAL_DAYS ))
}

record_success() {
    date +"%Y-%m-%d %H:%M:%S" > "$LAST_RUN_FILE"
}

wait_for_network() {
    # Without NetworkManager there is nothing to ask, so let apt try
    command -v nm-online &>/dev/null || return 0
    nm-online -q -t "$NETWORK_TIMEOUT"
}

open_terminal() {
    if command -v xdg-terminal-exec &>/dev/null; then
        xdg-terminal-exec "$@"
    elif command -v ptyxis &>/dev/null; then
        ptyxis -- "$@"
    elif command -v gnome-terminal &>/dev/null; then
        gnome-terminal -- "$@"
    elif command -v x-terminal-emulator &>/dev/null; then
        x-terminal-emulator -e "$@"
    else
        return 1
    fi
}

list_packages() {
    dpkg-query -W -f='${db:Status-Abbrev} ${binary:Package} ${Version}\n' |
        awk '$1 == "ii" { print $2, $3 }'

    # With the revision, since a snap can change without a new version number
    if command -v snap &>/dev/null; then
        snap list 2>/dev/null | awk 'NR > 1 { print "snap:" $1, $2 "(" $3 ")" }'
    fi
}

# Prints one line per package that is new or has another version than before
describe_changes() {
    awk '
        NR == FNR { old[$1] = $2; next }
        !($1 in old) { print "  " $1 " (new) " $2; next }
        old[$1] != $2 { print "  " $1 " " old[$1] " -> " $2 }
    ' <(echo "$1") <(echo "$2")
}

update_snaps() {
    local updates answer

    command -v snap &>/dev/null || return 0

    echo "🔍 Checking for snap updates..."
    updates=$(snap refresh --list) || return 1
    [[ -n "$updates" ]] || return 0

    echo "$updates"
    # snap refresh doesn't ask for confirmation itself
    read -r -p "Update these snaps? [Y/n] " answer || return 1
    [[ -z "$answer" || "$answer" == [Yy]* ]] || return 1

    sudo snap refresh
}

run_update() {
    local before after changes status

    before=$(list_packages)
    sudo apt update && sudo apt upgrade && update_snaps
    status=$?
    after=$(list_packages)
    changes=$(describe_changes "$before" "$after")

    if [[ $status -ne 0 ]]; then
        log_history "❌ Cancelled or failed"
    elif [[ -z "$changes" ]]; then
        log_history "✅ Nothing to upgrade"
    else
        log_history "✅ Upgraded"
    fi

    # Also logged after a failure, since some packages may have been installed
    if [[ -n "$changes" ]]; then
        echo "$changes" >> "$HISTORY_FILE"
    fi

    return "$status"
}
