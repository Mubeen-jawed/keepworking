#!/usr/bin/env python3
"""
keepworking for Linux: a tray toggle that keeps your laptop working with the lid closed.

While the switch is on, keepworking holds a systemd-logind inhibitor lock:

    what = handle-lid-switch:sleep:idle   mode = block

logind then ignores the lid switch and refuses to suspend, so Claude Code, Codex, builds,
downloads and any other agent keep running. The lock is a file descriptor owned by this
process; the kernel closes it when keepworking quits or crashes, so nothing is ever left on.

Desktop power managers (GNOME, KDE Plasma, Xfce) also get a regular suspend inhibition
where they offer one, so their own idle-suspend timers stand down too.

Needs PyGObject and (Ayatana)AppIndicator3. See README.md.
"""

from __future__ import annotations

import json
import os
import signal
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable, Protocol

APP_ID = "io.github.keepworking.Linux"
APP_NAME = "keepworking"
WHAT = "handle-lid-switch:sleep:idle"
WHY = "Keep running when the lid is closed"

HERE = Path(__file__).resolve().parent
ICON_DIR = HERE / "icons"


def config_dir() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
    return Path(base)


STATE_FILE = config_dir() / "keepworking" / "state.json"
# Where versions from before the rename (when the app was called Sleepless) kept it.
LEGACY_STATE_FILE = config_dir() / "sleepless" / "state.json"
AUTOSTART_FILE = config_dir() / "autostart" / "keepworking.desktop"


# ── State ──────────────────────────────────────────────────────────────────────

@dataclass
class State:
    enabled: bool = False
    first_run_done: bool = False

    @classmethod
    def load(cls, path: Path = STATE_FILE) -> "State":
        if path == STATE_FILE and not path.exists() and LEGACY_STATE_FILE.exists():
            try:
                path.parent.mkdir(parents=True, exist_ok=True)
                LEGACY_STATE_FILE.replace(path)
                LEGACY_STATE_FILE.parent.rmdir()
            except OSError:
                pass
        try:
            data = json.loads(path.read_text())
            return cls(enabled=bool(data.get("enabled")), first_run_done=bool(data.get("first_run_done")))
        except (OSError, ValueError):
            return cls()

    def save(self, path: Path = STATE_FILE) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        tmp.write_text(json.dumps({"enabled": self.enabled, "first_run_done": self.first_run_done}, indent=2))
        os.replace(tmp, path)


# ── Start at login ─────────────────────────────────────────────────────────────

def launch_command() -> str:
    script = str(Path(__file__).resolve())
    return f'"{sys.executable}" "{script}"'


def autostart_enabled(path: Path = AUTOSTART_FILE) -> bool:
    return path.exists()


def set_autostart(enabled: bool, path: Path = AUTOSTART_FILE) -> None:
    if enabled:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            "[Desktop Entry]\n"
            "Type=Application\n"
            f"Name={APP_NAME}\n"
            "Comment=Keep your laptop working with the lid closed\n"
            f"Exec={launch_command()}\n"
            f"Icon={ICON_DIR / 'keepworking-on.svg'}\n"
            "Terminal=false\n"
            "X-GNOME-Autostart-enabled=true\n"
        )
    else:
        path.unlink(missing_ok=True)


# ── Inhibitor ──────────────────────────────────────────────────────────────────

class Backend(Protocol):
    """The D-Bus calls keepworking needs. Swapped for a fake in tests."""

    def logind_inhibit(self, what: str, who: str, why: str, mode: str) -> int: ...
    def session_inhibit(self, who: str, why: str) -> list[Callable[[], None]]: ...


class Inhibitor:
    def __init__(self, backend: Backend):
        self._backend = backend
        self._fd: int | None = None
        self._session_releases: list[Callable[[], None]] = []

    @property
    def held(self) -> bool:
        return self._fd is not None

    def acquire(self) -> None:
        if self.held:
            return
        self._fd = self._backend.logind_inhibit(WHAT, APP_NAME, WHY, "block")
        try:
            self._session_releases = self._backend.session_inhibit(APP_NAME, WHY)
        except Exception:
            self._session_releases = []  # best effort; logind's lock is what matters

    def release(self) -> None:
        for release in self._session_releases:
            try:
                release()
            except Exception:
                pass
        self._session_releases = []
        if self._fd is not None:
            try:
                os.close(self._fd)
            except OSError:
                pass
            self._fd = None


class DBusBackend:
    """Real backend using Gio. Imports gi lazily so the rest of the module is testable anywhere."""

    def __init__(self) -> None:
        from gi.repository import Gio, GLib  # noqa: PLC0415

        self.Gio, self.GLib = Gio, GLib
        self.system = Gio.bus_get_sync(Gio.BusType.SYSTEM, None)
        try:
            self.session = Gio.bus_get_sync(Gio.BusType.SESSION, None)
        except Exception:
            self.session = None

    def logind_inhibit(self, what: str, who: str, why: str, mode: str) -> int:
        Gio, GLib = self.Gio, self.GLib
        result, fd_list = self.system.call_with_unix_fd_list_sync(
            "org.freedesktop.login1",
            "/org/freedesktop/login1",
            "org.freedesktop.login1.Manager",
            "Inhibit",
            GLib.Variant("(ssss)", (what, who, why, mode)),
            GLib.VariantType.new("(h)"),
            Gio.DBusCallFlags.NONE,
            -1,
            None,
            None,
        )
        index = result.unpack()[0]
        return fd_list.get(index)  # a dup we own; the list's copy closes with the list

    def session_inhibit(self, who: str, why: str) -> list[Callable[[], None]]:
        if self.session is None:
            return []
        releases: list[Callable[[], None]] = []

        # GNOME: org.gnome.SessionManager, flag 4 = suspend.
        cookie = self._call_session("org.gnome.SessionManager", "/org/gnome/SessionManager",
                                    "org.gnome.SessionManager", "Inhibit",
                                    ("(susu)", (APP_ID, 0, why, 4)))
        if cookie is not None:
            releases.append(lambda c=cookie: self._call_session(
                "org.gnome.SessionManager", "/org/gnome/SessionManager",
                "org.gnome.SessionManager", "Uninhibit", ("(u)", (c,))))
            return releases

        # KDE Plasma, Xfce and others: org.freedesktop.PowerManagement.Inhibit.
        for path in ("/org/freedesktop/PowerManagement/Inhibit", "/org/freedesktop/PowerManagement"):
            cookie = self._call_session("org.freedesktop.PowerManagement", path,
                                        "org.freedesktop.PowerManagement.Inhibit", "Inhibit",
                                        ("(ss)", (who, why)))
            if cookie is not None:
                releases.append(lambda c=cookie, p=path: self._call_session(
                    "org.freedesktop.PowerManagement", p,
                    "org.freedesktop.PowerManagement.Inhibit", "UnInhibit", ("(u)", (c,))))
                break
        return releases

    def _call_session(self, name, path, iface, method, args):
        try:
            result = self.session.call_sync(
                name, path, iface, method, self.GLib.Variant(*args), None,
                self.Gio.DBusCallFlags.NONE, 2000, None)
            values = result.unpack() if result is not None else ()
            return values[0] if values else 0
        except Exception:
            return None


# ── Controller ─────────────────────────────────────────────────────────────────

@dataclass
class Controller:
    inhibitor: Inhibitor
    state: State
    state_path: Path = STATE_FILE
    last_error: str | None = None
    listeners: list[Callable[[], None]] = field(default_factory=list)

    @property
    def enabled(self) -> bool:
        return self.inhibitor.held

    def restore_on_launch(self) -> None:
        """If it was on when keepworking last stopped (logout, crash, restart), turn it back on."""
        if self.state.enabled:
            self.set_enabled(True)

    def set_enabled(self, on: bool) -> None:
        try:
            if on:
                self.inhibitor.acquire()
            else:
                self.inhibitor.release()
            self.last_error = None
        except Exception as exc:  # e.g. polkit denied the inhibitor, logind not running
            self.last_error = friendly_error(exc)
        self.state.enabled = self.inhibitor.held
        self.state.save(self.state_path)
        for listener in self.listeners:
            listener()

    def shutdown(self, *, user_quit: bool) -> None:
        """Quit from the menu turns it off for good; logout keeps it on for next login."""
        self.inhibitor.release()
        if user_quit:
            self.state.enabled = False
            self.state.save(self.state_path)


def friendly_error(exc: Exception) -> str:
    text = str(exc)
    if "AccessDenied" in text or "not authorized" in text.lower():
        return "Not allowed to block lid and sleep (polkit)"
    if "ServiceUnknown" in text or "login1" in text:
        return "systemd-logind isn't available"
    return text.splitlines()[0][:80] if text else exc.__class__.__name__


# ── Tray UI ────────────────────────────────────────────────────────────────────

def load_indicator_module():
    import gi  # noqa: PLC0415

    for name in ("AyatanaAppIndicator3", "AppIndicator3"):
        try:
            gi.require_version(name, "0.1")
            module = __import__("gi.repository", fromlist=[name])
            return getattr(module, name)
        except (ValueError, ImportError, AttributeError):
            continue
    return None


def icon_name(on: bool) -> str:
    suffix = "-dark" if "1" in (os.environ.get("KEEPWORKING_DARK_ICON"), os.environ.get("SLEEPLESS_DARK_ICON")) else ""
    return f"keepworking-{'on' if on else 'off'}{suffix}"


class TrayUI:
    """
    The tray icon (StatusNotifierItem via AppIndicator) and its menu.
    Clicking the icon opens the menu, whose first item is the switch, like the Wi‑Fi and Bluetooth menus.
    """

    def __init__(self, app, controller: Controller):
        import gi  # noqa: PLC0415

        gi.require_version("Gtk", "3.0")
        from gi.repository import Gtk  # noqa: PLC0415

        self.Gtk = Gtk
        self.app = app
        self.controller = controller
        self._updating = False

        menu = Gtk.Menu()
        self.status_item = Gtk.MenuItem(label="")
        self.status_item.set_sensitive(False)
        menu.append(self.status_item)
        menu.append(Gtk.SeparatorMenuItem())

        self.toggle_item = Gtk.CheckMenuItem(label="Keep running when lid is closed")
        self.toggle_item.connect("toggled", self._on_toggle)
        menu.append(self.toggle_item)

        menu.append(Gtk.SeparatorMenuItem())
        self.autostart_item = Gtk.CheckMenuItem(label="Start at login")
        self.autostart_item.connect("toggled", self._on_autostart)
        menu.append(self.autostart_item)

        quit_item = Gtk.MenuItem(label="Quit keepworking")
        quit_item.connect("activate", lambda *_: app.quit_from_menu())
        menu.append(quit_item)
        menu.show_all()
        self.menu = menu

        AppIndicator = load_indicator_module()
        self.indicator = None
        self.status_icon = None
        if AppIndicator is not None:
            self.indicator = AppIndicator.Indicator.new_with_path(
                APP_ID, icon_name(False), AppIndicator.IndicatorCategory.HARDWARE, str(ICON_DIR))
            self.indicator.set_title(APP_NAME)
            self.indicator.set_status(AppIndicator.IndicatorStatus.ACTIVE)
            self.indicator.set_menu(menu)
            # Middle-click flips the switch directly.
            self.indicator.set_secondary_activate_target(self.toggle_item)
        else:
            # Old XEmbed tray (Xfce, MATE, Cinnamon on X11) when AppIndicator isn't installed.
            self.status_icon = Gtk.StatusIcon()
            self.status_icon.set_title(APP_NAME)
            popup = lambda icon, button, time: menu.popup(None, None, Gtk.StatusIcon.position_menu, icon, button, time)
            self.status_icon.connect("popup-menu", popup)
            self.status_icon.connect("activate", lambda icon: popup(icon, 1, Gtk.get_current_event_time()))

        controller.listeners.append(self.refresh)
        self.refresh()

    def refresh(self) -> None:
        on = self.controller.enabled
        self._updating = True
        self.toggle_item.set_active(on)
        self.autostart_item.set_active(autostart_enabled())
        self._updating = False

        if self.controller.last_error:
            status = f"Couldn't turn on: {self.controller.last_error}"
        elif on:
            status = "On · keeps working with the lid closed"
        else:
            status = "Off · closing the lid sleeps normally"
        self.status_item.set_label(status)

        tooltip = f"{APP_NAME}: {'On' if on else 'Off'}"
        if self.indicator is not None:
            self.indicator.set_icon_full(icon_name(on), tooltip)
        else:
            self.status_icon.set_from_file(str(ICON_DIR / f"{icon_name(on)}.svg"))
            self.status_icon.set_tooltip_text(tooltip)

    def _on_toggle(self, item) -> None:
        if self._updating:
            return
        self.controller.set_enabled(item.get_active())

    def _on_autostart(self, item) -> None:
        if self._updating:
            return
        try:
            set_autostart(item.get_active())
        except OSError:
            pass
        self.refresh()


def main() -> int:
    try:
        import gi  # noqa: PLC0415

        gi.require_version("Gtk", "3.0")
        from gi.repository import Gio, GLib, Gtk  # noqa: PLC0415
    except (ImportError, ValueError):
        sys.stderr.write(
            "keepworking needs PyGObject and GTK 3.\n"
            "  Ubuntu/Debian: sudo apt install python3-gi gir1.2-gtk-3.0 gir1.2-ayatanaappindicator3-0.1\n"
            "  Fedora:        sudo dnf install python3-gobject gtk3 libayatana-appindicator-gtk3\n"
            "  Arch:          sudo pacman -S python-gobject gtk3 libayatana-appindicator\n")
        return 1

    class App(Gtk.Application):
        def __init__(self):
            super().__init__(application_id=APP_ID, flags=Gio.ApplicationFlags.FLAGS_NONE)
            self.controller: Controller | None = None
            self.ui: TrayUI | None = None
            self._user_quit = False

        def do_startup(self):
            Gtk.Application.do_startup(self)
            state = State.load()
            first_run = not state.first_run_done
            if first_run:
                try:
                    set_autostart(True)
                except OSError:
                    pass
                state.first_run_done = True
                state.save()

            self.controller = Controller(Inhibitor(DBusBackend()), state)
            self.controller.restore_on_launch()
            self.ui = TrayUI(self, self.controller)
            self.hold()  # no windows; stay alive for the tray icon

            for sig in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
                GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, sig, self._on_signal)

        def do_activate(self):
            pass  # launching again while running does nothing; the icon is already there

        def _on_signal(self):
            self.quit()
            return GLib.SOURCE_REMOVE

        def quit_from_menu(self):
            self._user_quit = True
            self.quit()

        def do_shutdown(self):
            if self.controller is not None:
                self.controller.shutdown(user_quit=self._user_quit)
            Gtk.Application.do_shutdown(self)

    return App().run(sys.argv[:1])


if __name__ == "__main__":
    sys.exit(main())
