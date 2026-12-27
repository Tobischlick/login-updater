#!/bin/bash
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "$SCRIPT_PATH")"
source "$SCRIPT_DIR/lib_utils.sh"

show_help() {
    cat <<'HELP'
Usage: update.sh [OPTION]

Without an option, opens a terminal for the update if one is due.

  -n, --now    Update now in this terminal, even if none is due
  -h, --help   Show this help
HELP
}

MODE="login"
case "$1" in
    "") ;;
    --now|-n) MODE="now" ;;
    # Used internally for the terminal that opens at login
    --window) MODE="window" ;;
    --help|-h) show_help; exit 0 ;;
    *) echo "❌ Unknown option: $1" >&2; show_help >&2; exit 1 ;;
esac

load_config "$SCRIPT_DIR/../.env" || exit 1

if ! mkdir -p "$STATE_DIR"; then
    echo "❌ Error: Could not create $STATE_DIR!" >&2
    exit 1
fi

if [[ "$MODE" == "login" ]]; then
    if ! is_update_due; then
        echo "⏭️ No update due. Last run: $(cat "$LAST_RUN_FILE")"
        exit 0
    fi

    if ! wait_for_network; then
        echo "❌ No network connection, trying again at the next login." >&2
        log_history "❌ Skipped: no network connection"
        exit 1
    fi

    if ! open_terminal "$SCRIPT_PATH" --window; then
        echo "❌ Error: Could not open a terminal!" >&2
        log_history "❌ Skipped: could not open a terminal"
        exit 1
    fi
    exit 0
fi

if ! acquire_lock; then
    echo "⏳ Another update is already running."
    STATUS=1
else
    echo "🔄 Updating the system..."
    run_update
    STATUS=$?

    if [[ $STATUS -eq 0 ]]; then
        record_success
        echo "✅ Done."
    else
        echo "❌ The update was cancelled or failed. It will be offered again at the next login."
    fi
fi

if [[ "$MODE" == "window" ]]; then
    read -r -p "Press Enter to close"
fi

exit "$STATUS"
