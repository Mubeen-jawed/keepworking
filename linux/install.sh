#!/bin/sh
# Installs Sleepless for the current user (no root needed) and starts it.
#   ./install.sh             install and start
#   ./install.sh --uninstall stop and remove everything
set -eu

SRC="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$DATA/sleepless"
BIN="$HOME/.local/bin/sleepless"
DESKTOP="$DATA/applications/sleepless.desktop"
AUTOSTART="$CONFIG/autostart/sleepless.desktop"

stop_running() {
    pkill -TERM -f "$DEST/sleepless.py" 2>/dev/null || true
}

if [ "${1:-}" = "--uninstall" ]; then
    # Quitting releases the inhibitor lock, so normal lid and sleep behaviour comes straight back.
    stop_running
    rm -rf "$DEST" "$CONFIG/sleepless"
    rm -f "$BIN" "$DESKTOP" "$AUTOSTART"
    echo "Sleepless removed."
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
    echo "Sleepless needs PyGObject, GTK 3 and AppIndicator. Install them with:"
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
    echo "Warning: systemd-logind wasn't found. Sleepless needs it to block lid-close sleep."
fi

stop_running
mkdir -p "$DEST/icons" "$(dirname "$BIN")" "$(dirname "$DESKTOP")"
cp "$SRC/sleepless.py" "$DEST/"
cp "$SRC"/icons/*.svg "$DEST/icons/"
chmod +x "$DEST/sleepless.py"
ln -sf "$DEST/sleepless.py" "$BIN"

cat > "$DESKTOP" <<EOF
[Desktop Entry]
Type=Application
Name=Sleepless
Comment=Keep your laptop working with the lid closed
Exec=python3 "$DEST/sleepless.py"
Icon=$DEST/icons/sleepless-on.svg
Terminal=false
Categories=Utility;System;
EOF

# Keep an existing autostart entry pointing at the installed copy.
if [ -f "$AUTOSTART" ]; then
    sed -i "s|^Exec=.*|Exec=python3 \"$DEST/sleepless.py\"|" "$AUTOSTART"
fi

nohup python3 "$DEST/sleepless.py" >/dev/null 2>&1 &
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
