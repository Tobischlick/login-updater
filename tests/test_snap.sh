#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

echo "🧪 Testing: Snap Updates..."

"$APP/src/update.sh" --now >/dev/null </dev/null || fail "a run without snap updates failed"
[[ ! -e "$TEST_HOME/snap_calls" ]] || fail "snap refresh ran without updates"
pass "Asks nothing when all snaps are up to date."

printf 'Name Version Rev\nbrowser 1.0 11\n' > "$TEST_HOME/snap_updates"

for answer in "n" "later"; do
    rm -f "$STATE/last_run"
    "$APP/src/update.sh" --now >/dev/null <<< "$answer" && fail "'$answer' should cancel the run"
    [[ ! -e "$TEST_HOME/snap_calls" ]] || fail "snap refresh ran after '$answer'"
    [[ ! -e "$STATE/last_run" ]] || fail "a cancelled snap update must not count as a run"
done
"$APP/src/update.sh" --now >/dev/null </dev/null && fail "a missing answer should cancel the run"
[[ ! -e "$TEST_HOME/snap_calls" ]] || fail "snap refresh ran without an answer"
pass "Declining cancels the run."

"$APP/src/update.sh" --now >/dev/null <<< "" || fail "confirming with Enter failed"
[[ "$(cat "$TEST_HOME/snap_calls")" == "refresh" ]] || fail "wrong snap call"
[[ -s "$STATE/last_run" ]] || fail "last_run was not written"
grep -qF "  snap:browser 1.0(10) -> 1.0(11)" "$STATE/history.log" || fail "the updated snap was not logged"
pass "Updates and logs snaps after confirming."

rm "$TEST_HOME/snap_calls" "$STATE/last_run"
fake apt 'exit 1'
"$APP/src/update.sh" --now >/dev/null <<< "y" && fail "a failed apt run should be an error"
[[ ! -e "$TEST_HOME/snap_calls" ]] || fail "snap refresh ran after apt failed"
pass "Skips snaps when apt fails."

fake apt 'exit 0'
fake snap '[[ "$1" == list ]]'
"$APP/src/update.sh" --now &>/dev/null && fail "a failed snap check should be an error"
[[ ! -e "$STATE/last_run" ]] || fail "a failed snap check must not count as a run"
pass "A failed snap check does not count."

source "$APP/src/lib_utils.sh"
# Pretends that snap is not installed
command() { [[ "$2" != snap ]] && builtin command "$@"; }
update_snaps || fail "a system without snap should be fine"
pass "Works without snap."
