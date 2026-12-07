#!/bin/sh
# Installs keepworking for the current user (no root needed) and starts it.
#   ./install.sh             install and start
#   ./install.sh --uninstall stop and remove everything
set -eu

SRC="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$DATA/keepworking"
BIN="$HOME/.local/bin/keepworking"
DESKTOP="$DATA/applications/keepworking.desktop"
AUTOSTART="$CONFIG/autostart/keepworking.desktop"

stop_running() {
    pkill -TERM -f "$DEST/keepworking.py" 2>/dev/null || true
}

# Before the rename the app was called Sleepless and installed under these names.
remove_legacy() {
    pkill -TERM -f "$DATA/sleepless/sleepless.py" 2>/dev/null || true
    rm -rf "$DATA/sleepless"
    rm -f "$HOME/.local/bin/sleepless" "$DATA/applications/sleepless.desktop"
}

if [ "${1:-}" = "--uninstall" ]; then
    # Quitting releases the inhibitor lock, so normal lid and sleep behaviour comes straight back.
    stop_running
    remove_legacy
    rm -rf "$DEST" "$CONFIG/keepworking" "$CONFIG/sleepless"
    rm -f "$CONFIG/autostart/sleepless.desktop"
    rm -f "$BIN" "$DESKTOP" "$AUTOSTART"
    echo "keepworking removed."
    exit 0
fi

# Dependencies
missing=""
python3 -c 'import gi; gi.require_version("Gtk", "3.0"); from gi.repository import Gtk' 2>/dev/null || missing="gtk"
python3 - <<'EOF' 2>/dev/null || missing="$missing appindicator"
import gi
for name in ("AyatanaAppIndicator3", "AppIndicator3"):
    try:
        gi.require_version(name, "0.1"); __import__("gi.repository", fromlist=[name]); break
    except (ValueError, ImportError):
        pass
else:
    raise SystemExit(1)
EOF

if [ -n "$missing" ]; then
    echo "keepworking needs PyGObject, GTK 3 and AppIndicator. Install them with:"
    if command -v apt >/dev/null 2>&1; then
        echo "  sudo apt install python3-gi gir1.2-gtk-3.0 gir1.2-ayatanaappindicator3-0.1"
    elif command -v dnf >/dev/null 2>&1; then
        echo "  sudo dnf install python3-gobject gtk3 libayatana-appindicator-gtk3"
    elif command -v pacman >/dev/null 2>&1; then
        echo "  sudo pacman -S python-gobject gtk3 libayatana-appindicator"
    elif command -v zypper >/dev/null 2>&1; then
        echo "  sudo zypper install python3-gobject-Gdk typelib-1_0-AyatanaAppIndicator3-0_1"
    else
        echo "  PyGObject (python3-gi), GTK 3 and libayatana-appindicator (GTK 3)"
    fi
    case " $missing " in
        *" gtk "*) exit 1 ;;
    esac
    echo "Continuing without AppIndicator: the icon falls back to the old X11 tray, which only some desktops show."
fi

if ! command -v loginctl >/dev/null 2>&1; then
    echo "Warning: systemd-logind wasn't found. keepworking needs it to block lid-close sleep."
fi

stop_running
# Carry over an autostart entry from before the rename.
if [ -f "$CONFIG/autostart/sleepless.desktop" ]; then
    mkdir -p "$(dirname "$AUTOSTART")"
    mv "$CONFIG/autostart/sleepless.desktop" "$AUTOSTART"
    sed -i -e "s|^Name=.*|Name=keepworking|" -e "s|^Icon=.*|Icon=$DEST/icons/keepworking-on.svg|" "$AUTOSTART"
fi
remove_legacy
mkdir -p "$DEST/icons" "$(dirname "$BIN")" "$(dirname "$DESKTOP")"
cp "$SRC/keepworking.py" "$DEST/"
cp "$SRC"/icons/*.svg "$DEST/icons/"
chmod +x "$DEST/keepworking.py"
ln -sf "$DEST/keepworking.py" "$BIN"

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=keepworking
Comment=Keep your laptop working with the lid closed
Exec=python3 "$DEST/keepworking.py"
Icon=$DEST/icons/keepworking-on.svg
Terminal=false
Categories=Utility;System;
EOF

# Keep an existing autostart entry pointing at the installed copy.
if [ -f "$AUTOSTART" ]; then
    sed -i "s|^Exec=.*|Exec=python3 \"$DEST/keepworking.py\"|" "$AUTOSTART"
fi

nohup python3 "$DEST/keepworking.py" >/dev/null 2>&1 &
echo "Installed to $DEST and started. Look for the cup in your top bar or system tray."

case "${XDG_CURRENT_DESKTOP:-}" in
    *GNOME*)
        if ! gnome-extensions list --enabled 2>/dev/null | grep -qi -e appindicator -e ubuntu-appindicators; then
            echo
            echo "GNOME hides tray icons unless the 'AppIndicator and KStatusNotifierItem Support' extension is on."
            echo "Ubuntu ships it. Elsewhere, install it (e.g. gnome-shell-extension-appindicator) and log out and back in."
        fi
        ;;
esac
