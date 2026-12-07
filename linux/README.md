# keepworking for Linux

A tray toggle that keeps your Linux laptop working with the lid closed, so Claude Code, Codex, scripts, builds, downloads and any other agent keep running.

A cup sits in the top bar or system tray, next to Wi‑Fi and Bluetooth. It steams while the laptop keeps working with the lid closed. Click it for a menu with the switch at the top:

- **Keep running when lid is closed:**
  - **On:** closing the lid doesn't suspend the laptop, and idle suspend is blocked. Everything keeps running.
  - **Off:** your normal lid and suspend settings apply.
- **Start at login** (on after the first launch)
- **Quit keepworking** (turns it off)

Middle-click the cup to flip the switch without opening the menu.

## Install

Needs systemd (Ubuntu, Fedora, Debian, Arch, openSUSE, Pop!_OS, Mint and most others), Python 3, PyGObject with GTK 3, and AppIndicator.

```sh
# Ubuntu / Debian / Mint / Pop!_OS
sudo apt install python3-gi gir1.2-gtk-3.0 gir1.2-ayatanaappindicator3-0.1
# Fedora
sudo dnf install python3-gobject gtk3 libayatana-appindicator-gtk3
# Arch
sudo pacman -S python-gobject gtk3 libayatana-appindicator
```

```sh
cd linux
sh install.sh
```

This installs into `~/.local/share/keepworking` (no root) and starts it.

**GNOME:** GNOME only shows tray icons with the **AppIndicator and KStatusNotifierItem Support** extension. Ubuntu ships it turned on. On Fedora and other vanilla-GNOME distros, install `gnome-shell-extension-appindicator`, turn it on in **Extensions**, and log out and back in. KDE Plasma, Xfce, Cinnamon, MATE and Budgie show it out of the box.

On a light panel, use the dark icon instead: add `KEEPWORKING_DARK_ICON=1` to the `Exec=` line in `~/.config/autostart/keepworking.desktop`. KDE recolors the icon to match its panel on its own.

## How it works

Linux has an official API for this, so there's nothing to change and restore. While the switch is on, keepworking holds a [systemd-logind inhibitor lock](https://systemd.io/INHIBITOR_LOCKS/):

```
what=handle-lid-switch:sleep:idle  mode=block
```

- `handle-lid-switch` makes logind ignore the lid. Low-level locks like this are always honored, whatever `LidSwitchIgnoreInhibited` says in `logind.conf`.
- `sleep` makes logind refuse to suspend, including when a desktop power manager like KDE's PowerDevil or GNOME's idle timer asks.
- keepworking also asks GNOME (`org.gnome.SessionManager`) or KDE/Xfce (`org.freedesktop.PowerManagement.Inhibit`) not to suspend, so their own timers stand down too.

The lock is a file descriptor owned by the keepworking process. Polkit lets the active local user take it without a password. When keepworking quits or crashes, the kernel closes it and normal sleep comes straight back, so it can never be left on by accident.

Check it's working while it's on:

```sh
systemd-inhibit --list
```

keepworking should be listed with `handle-lid-switch:sleep:idle` and `block`.

The switch's state is saved in `~/.config/keepworking/state.json`:

- **Log out or restart:** keepworking turns back on at next login if it was on.
- **Quit keepworking:** it stays off.

## Limits

- While it's on, Suspend from the system menu is blocked too, since that's the same lock. Depending on your desktop, the option is hidden, does nothing, or asks for an admin password. Turn the switch off to suspend.
- Critical battery handling (UPower) may still hibernate or power off, to protect your battery.
- A laptop running in a closed bag gets hot. Keep it somewhere ventilated.
- If an admin has set `HandleLidSwitch=` in `/etc/systemd/logind.conf` and also locked down polkit, the lock may be refused. The menu then says **Couldn't turn on**.

## Uninstall

```sh
sh install.sh --uninstall
```

This quits keepworking, which releases the lock, and removes the app, its menu entry, autostart entry and saved state.

## Develop

```sh
python3 -m unittest test_keepworking.py
```

The tests use a fake D-Bus backend, so they run anywhere, including on macOS and Windows.
