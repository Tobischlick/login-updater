#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

echo "🧪 Testing: Update Run..."

"$APP/src/update.sh" --now >/dev/null || fail "--now failed"
[[ "$(cat "$TEST_HOME/apt_calls")" == "update"$'\n'"upgrade" ]] || fail "wrong apt calls"
[[ -s "$STATE/last_run" ]] || fail "last_run was not written"
grep -q "Nothing to upgrade" "$STATE/history.log" || fail "the run was not logged"
pass "Runs apt and records a run without upgrades."

"$APP/src/update.sh" -n >/dev/null || fail "-n failed"
[[ $(wc -l < "$TEST_HOME/apt_calls") -eq 4 ]] || fail "-n should ignore the last run"
pass "--now ignores the last run."

# shellcheck disable=SC2016
fake apt '[[ "$1" == upgrade ]] && printf "ii  demo 1.1\nii  extra 2.0\n" > "$TEST_HOME/packages"; exit 0'
echo | "$APP/src/update.sh" --window >/dev/null || fail "--window failed"
grep -qF "  demo 1.0 -> 1.1" "$STATE/history.log" || fail "the upgraded package was not logged"
grep -qF "  extra (new) 2.0" "$STATE/history.log" || fail "the new package was not logged"
pass "Logs upgraded and new packages."

rm "$STATE/last_run"
# shellcheck disable=SC2016
fake apt '[[ "$1" != upgrade ]]'
"$APP/src/update.sh" --now >/dev/null && fail "a cancelled upgrade should be an error"
[[ ! -e "$STATE/last_run" ]] || fail "a cancelled upgrade must not count as a run"
grep -q "Cancelled or failed" "$STATE/history.log" || fail "the cancelled upgrade was not logged"
pass "A cancelled upgrade does not count."

# shellcheck disable=SC2016
fake apt 'echo "$1" >> "$TEST_HOME/failed_calls"; exit 1'
"$APP/src/update.sh" --now >/dev/null && fail "a failed apt update should be an error"
[[ "$(cat "$TEST_HOME/failed_calls")" == "update" ]] || fail "upgrade ran after a failed update"
[[ ! -e "$STATE/last_run" ]] || fail "a failed update must not count as a run"
pass "Stops when apt update fails."

rm "$TEST_HOME/failed_calls"
exec 8>"$STATE/.lock"
flock -n 8
"$APP/src/update.sh" --now >/dev/null 8>&- && fail "a second run should be refused"
[[ ! -e "$TEST_HOME/failed_calls" ]] || fail "apt ran despite the lock"
pass "Two runs never overlap."

"$APP/src/update.sh" --unknown &>/dev/null && fail "an unknown option should be an error"
pass "Unknown options are rejected."
