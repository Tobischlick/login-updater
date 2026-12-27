#!/bin/bash
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTOSTART_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
AUTOSTART_FILE="$AUTOSTART_DIR/login-updater.desktop"

case "$1" in
    "") ;;
    --uninstall)
        rm -f "$AUTOSTART_FILE" || exit 1
        echo "✅ Removed $AUTOSTART_FILE"
        exit 0
        ;;
    *)
        echo "Usage: install.sh [--uninstall]" >&2
        exit 1
        ;;
esac

# These characters have a special meaning in the Exec line of a .desktop file
if [[ "$REPO_DIR" == *[\"\`\$\\%]* ]]; then
    echo "❌ Error: The path of this folder must not contain \" \` \$ \\ or %" >&2
    exit 1
fi

mkdir -p "$AUTOSTART_DIR" || exit 1
cat > "$AUTOSTART_FILE" <<DESKTOP || exit 1
[Desktop Entry]
Type=Application
Name=Login Updater
Comment=Offers system updates in a terminal after login.
Exec="$REPO_DIR/src/update.sh"
X-GNOME-Autostart-enabled=true
DESKTOP

echo "✅ Created $AUTOSTART_FILE"
echo "🔄 Updates will be offered at your next login."
