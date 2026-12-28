#!/bin/bash
# Sourced by every test: a throwaway home folder and fake system commands, so
# no test can reach the real sudo, apt, snap or terminal.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_HOME=$(mktemp -d)
trap 'rm -rf "$TEST_HOME"' EXIT

export TEST_HOME
export HOME="$TEST_HOME"
export XDG_STATE_HOME="$TEST_HOME/state"
export XDG_CONFIG_HOME="$TEST_HOME/config"
export PATH="$TEST_HOME/bin:$PATH"
STATE="$XDG_STATE_HOME/login-updater"

# A copy, so that a local .env never influences the tests
APP="$TEST_HOME/my app"
mkdir -p "$TEST_HOME/bin" "$STATE" "$APP"
cp -r "$REPO_DIR/src" "$REPO_DIR/install.sh" "$APP/"

fake() {
    printf '#!/bin/bash\n%s\n' "$2" > "$TEST_HOME/bin/$1"
    chmod +x "$TEST_HOME/bin/$1"
}

# shellcheck disable=SC2016
{
    fake sudo 'exec "$@"'
    fake apt 'echo "$*" >> "$TEST_HOME/apt_calls"'
    fake nm-online 'exit 0'
    fake xdg-terminal-exec 'printf "%s\n" "$@" > "$TEST_HOME/terminal_call"'
    fake dpkg-query 'cat "$TEST_HOME/packages"'
    fake snap 'case "$*" in
        list) cat "$TEST_HOME/snaps" ;;
        "refresh --list") cat "$TEST_HOME/snap_updates" ;;
        *) echo "$*" >> "$TEST_HOME/snap_calls"; cp "$TEST_HOME/snaps_new" "$TEST_HOME/snaps" ;;
    esac'
}
echo "ii  demo 1.0" > "$TEST_HOME/packages"
printf 'Name Version Rev\nbrowser 1.0 10\n' > "$TEST_HOME/snaps"
printf 'Name Version Rev\nbrowser 1.0 11\n' > "$TEST_HOME/snaps_new"
: > "$TEST_HOME/snap_updates"

pass() { echo "✅ Passed: $1"; }
fail() { echo "❌ Failed: $1"; exit 1; }
