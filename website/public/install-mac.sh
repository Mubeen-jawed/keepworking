#!/usr/bin/env bash
# Installs keepworking for macOS (keepworking.app) and opens it.
#
#   curl -fsSL https://raw.githubusercontent.com/Mubeen-jawed/keepworking/main/website/public/install-mac.sh | bash
#
# Downloads the latest build from GitHub, replaces any older copy, and launches it.
# Re-run it any time to update. Nothing here needs sudo.

# Everything lives in main(), which only runs on the last line, so a download that's cut off
# halfway can't run half a script.
main() {
    set -euo pipefail

    local url="${KEEPWORKING_URL:-https://github.com/Mubeen-jawed/keepworking/releases/download/macos-latest/keepworking-macos.zip}"
    local app_name="keepworking.app"

    say()  { printf '\033[1m%s\033[0m\n' "$*"; }
    fail() { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

    [ "$(uname -s)" = "Darwin" ] || fail "This installer is for macOS. For Windows and Linux, download from https://keepworking.revenuelyft.com"

    local version major
    version="$(sw_vers -productVersion)"
    major="${version%%.*}"
    [ "$major" -ge 14 ] || fail "keepworking needs macOS 14 (Sonoma) or newer. This Mac has macOS $version."

    local tmp
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT

    say "Downloading keepworking…"
    curl -fL --progress-bar "$url" -o "$tmp/keepworking.zip" ||
        fail "Download failed. Check your connection and try again."

    ditto -x -k "$tmp/keepworking.zip" "$tmp/unpacked" || fail "The download looks damaged. Try again."
    [ -d "$tmp/unpacked/$app_name" ] || fail "The download didn't contain $app_name."
    codesign --verify --strict "$tmp/unpacked/$app_name" 2>/dev/null ||
        fail "The app's signature didn't verify, so it wasn't installed."

    # /Applications if this account can write there (admins can), otherwise ~/Applications.
    local dest="/Applications"
    if [ ! -w "$dest" ]; then
        dest="$HOME/Applications"
        mkdir -p "$dest"
    fi

    # The app was called Sleepless before the rename; close and replace that too.
    local proc
    for proc in keepworking Sleepless; do
        if pgrep -x "$proc" >/dev/null 2>&1; then
            say "Closing the running copy…"
            osascript -e "tell application \"$proc\" to quit" >/dev/null 2>&1 || true
            for _ in 1 2 3 4 5 6 7 8 9 10; do
                pgrep -x "$proc" >/dev/null 2>&1 || break
                sleep 0.5
            done
            pkill -x "$proc" 2>/dev/null || true
        fi
    done

    say "Installing to ${dest}…"
    rm -rf "${dest:?}/$app_name"
    ditto "$tmp/unpacked/$app_name" "$dest/$app_name"
    # Downloaded with curl, so it isn't quarantined; clear it anyway in case something added it.
    xattr -dr com.apple.quarantine "$dest/$app_name" 2>/dev/null || true
    local old
    for old in "/Applications/Sleepless.app" "$HOME/Applications/Sleepless.app"; do
        if [ -d "$old" ] && [ -w "$(dirname "$old")" ]; then
            rm -rf "$old"
        fi
    done

    open "$dest/$app_name"

    echo
    say "Done. Look for the cup in your menu bar."
    echo "Click it and turn on Prevent Sleep before you close the lid. macOS asks for your"
    echo "administrator password to change the sleep setting."
    echo "Choose Open at Login in its menu to start it automatically."
    echo "To update later, run the same command again."
}

main "$@"
