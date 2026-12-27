#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

echo "🧪 Testing: Login Mode..."

"$APP/src/update.sh" >/dev/null || fail "login run failed"
[[ "$(cat "$TEST_HOME/terminal_call")" == "$APP/src/update.sh"$'\n'"--window" ]] ||
    fail "the terminal was not opened with the right command"
[[ ! -e "$STATE/last_run" ]] || fail "opening the terminal must not count as a run"
pass "Opens a terminal when an update is due."

rm "$TEST_HOME/terminal_call"
date +"%Y-%m-%d %H:%M:%S" > "$STATE/last_run"
"$APP/src/update.sh" >/dev/null || fail "a run that is not due should exit with 0"
[[ ! -e "$TEST_HOME/terminal_call" ]] || fail "a terminal opened although no update is due"
pass "Opens nothing when no update is due."

rm "$STATE/last_run"
fake nm-online 'exit 1'
"$APP/src/update.sh" &>/dev/null && fail "a missing network should be an error"
[[ ! -e "$TEST_HOME/terminal_call" ]] || fail "a terminal opened without a network"
grep -q "no network" "$STATE/history.log" || fail "the missing network was not logged"
pass "Skips the update without a network."

fake nm-online 'exit 0'
fake xdg-terminal-exec 'exit 1'
"$APP/src/update.sh" &>/dev/null && fail "a terminal that fails should be an error"
grep -q "could not open a terminal" "$STATE/history.log" || fail "the terminal error was not logged"
pass "Reports a terminal that cannot be opened."

[[ ! -e "$TEST_HOME/apt_calls" ]] || fail "login mode must not call apt itself"
pass "Never calls apt outside the terminal."
