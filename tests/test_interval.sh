#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"
source "$APP/src/lib_utils.sh"

echo "🧪 Testing: Interval Logic..."
load_config "/does/not/exist"

is_update_due || fail "a first run should be due"
pass "First run is due."

record_success
is_update_due && fail "a second run on the same day should not be due"
pass "Second run on the same day is not due."

echo "$(date -d yesterday +%Y-%m-%d) 23:59:59" > "$LAST_RUN_FILE"
is_update_due || fail "a run from yesterday should make an update due"
pass "Due on the next calendar day."

INTERVAL_DAYS=7
echo "$(date -d '6 days ago' +%Y-%m-%d) 12:00:00" > "$LAST_RUN_FILE"
is_update_due && fail "6 days should not be due with INTERVAL_DAYS=7"
echo "$(date -d '7 days ago' +%Y-%m-%d) 12:00:00" > "$LAST_RUN_FILE"
is_update_due || fail "7 days should be due with INTERVAL_DAYS=7"
pass "INTERVAL_DAYS is respected."

for content in "" "garbage" "2026-99-99 12:00:00" "2999-01-01 12:00:00"; do
    echo "$content" > "$LAST_RUN_FILE"
    is_update_due || fail "'$content' in last_run should count as due"
done
pass "Broken and future dates count as due."
