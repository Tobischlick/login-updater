#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"
source "$APP/src/lib_utils.sh"

echo "🧪 Testing: Configuration..."
ENV_FILE="$TEST_HOME/test.env"

load_config "/does/not/exist" || fail "a missing .env should be fine"
[[ "$INTERVAL_DAYS" == 1 && "$NETWORK_TIMEOUT" == 60 ]] || fail "wrong defaults"
pass "Defaults apply without .env."

echo "INTERVAL_DAYS=7" > "$ENV_FILE"
load_config "$ENV_FILE" || fail "a valid .env was rejected"
[[ "$INTERVAL_DAYS" == 7 && "$NETWORK_TIMEOUT" == 60 ]] || fail ".env was not applied"
pass ".env overrides the defaults."

for line in "INTERVAL_DAYS=0" "INTERVAL_DAYS=daily" "INTERVAL_DAYS=08" "NETWORK_TIMEOUT=-1"; do
    echo "$line" > "$ENV_FILE"
    load_config "$ENV_FILE" 2>/dev/null && fail "$line should be rejected"
done
pass "Invalid values are rejected."

load_config "$REPO_DIR/.env.example" || fail ".env.example is not valid"
pass ".env.example is valid."
