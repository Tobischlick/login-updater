#!/bin/bash
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

echo "🧪 Testing: Installer..."
FILE="$XDG_CONFIG_HOME/autostart/login-updater.desktop"

"$APP/install.sh" >/dev/null || fail "install.sh failed"
grep -qxF "Exec=\"$APP/src/update.sh\"" "$FILE" || fail "wrong Exec line"
pass "Creates the autostart file."

if command -v desktop-file-validate &>/dev/null; then
    desktop-file-validate "$FILE" || fail "the autostart file is not valid"
    pass "The autostart file is valid."
fi

touch "$XDG_CONFIG_HOME/autostart/other.desktop"
"$APP/install.sh" --uninstall >/dev/null || fail "--uninstall failed"
[[ ! -e "$FILE" ]] || fail "the autostart file is still there"
[[ -e "$XDG_CONFIG_HOME/autostart/other.desktop" ]] || fail "another autostart file was removed"
pass "--uninstall removes only its own file."

mv "$APP" "$TEST_HOME/100%"
"$TEST_HOME/100%/install.sh" &>/dev/null && fail "a path with % should be rejected"
[[ ! -e "$FILE" ]] || fail "a file was written for an unsupported path"
pass "Unsupported paths are rejected."
