"""Tests for the parts of keepworking that don't need a desktop: python3 -m unittest test_keepworking.py"""

import os
import tempfile
import unittest
from pathlib import Path

import keepworking as s


class FakeBackend:
    def __init__(self, fail=False, session_fail=False):
        self.fail = fail
        self.session_fail = session_fail
        self.calls = []
        self.session_released = 0
        self.fds = []

    def logind_inhibit(self, what, who, why, mode):
        self.calls.append((what, who, why, mode))
        if self.fail:
            raise RuntimeError("GDBus.Error:org.freedesktop.DBus.Error.AccessDenied: Permission denied")
        r, w = os.pipe()
        os.close(w)
        self.fds.append(r)
        return r

    def session_inhibit(self, who, why):
        if self.session_fail:
            raise RuntimeError("no session manager")
        return [self._release]

    def _release(self):
        self.session_released += 1


def fd_open(fd):
    try:
        os.fstat(fd)
        return True
    except OSError:
        return False


class KeepworkingTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.state_path = self.dir / "keepworking" / "state.json"

    def tearDown(self):
        self.tmp.cleanup()

    def controller(self, backend, state=None):
        return s.Controller(s.Inhibitor(backend), state or s.State(), state_path=self.state_path)

    def test_on_takes_block_lock_on_lid_and_sleep(self):
        backend = FakeBackend()
        c = self.controller(backend)
        c.set_enabled(True)
        self.assertTrue(c.enabled)
        self.assertEqual(backend.calls, [("handle-lid-switch:sleep:idle", "keepworking", s.WHY, "block")])
        self.assertTrue(s.State.load(self.state_path).enabled)

    def test_off_closes_the_lock_and_session_inhibit(self):
        backend = FakeBackend()
        c = self.controller(backend)
        c.set_enabled(True)
        fd = backend.fds[0]
        c.set_enabled(False)
        self.assertFalse(c.enabled)
        self.assertFalse(fd_open(fd))
        self.assertEqual(backend.session_released, 1)
        self.assertFalse(s.State.load(self.state_path).enabled)

    def test_turning_on_twice_takes_one_lock(self):
        backend = FakeBackend()
        c = self.controller(backend)
        c.set_enabled(True)
        c.set_enabled(True)
        self.assertEqual(len(backend.calls), 1)

    def test_denied_lock_reports_error_and_stays_off(self):
        c = self.controller(FakeBackend(fail=True))
        c.set_enabled(True)
        self.assertFalse(c.enabled)
        self.assertEqual(c.last_error, "Not allowed to block lid and sleep (polkit)")
        self.assertFalse(s.State.load(self.state_path).enabled)

    def test_session_inhibit_failure_is_not_fatal(self):
        c = self.controller(FakeBackend(session_fail=True))
        c.set_enabled(True)
        self.assertTrue(c.enabled)
        self.assertIsNone(c.last_error)

    def test_relaunch_restores_on(self):
        self.controller(FakeBackend()).set_enabled(True)
        backend = FakeBackend()
        c = self.controller(backend, s.State.load(self.state_path))
        c.restore_on_launch()
        self.assertTrue(c.enabled)

    def test_logout_keeps_it_on_for_next_login_but_quit_turns_it_off(self):
        backend = FakeBackend()
        c = self.controller(backend)
        c.set_enabled(True)
        c.shutdown(user_quit=False)
        self.assertFalse(fd_open(backend.fds[0]))
        self.assertTrue(s.State.load(self.state_path).enabled)

        c2 = self.controller(FakeBackend(), s.State.load(self.state_path))
        c2.restore_on_launch()
        c2.shutdown(user_quit=True)
        self.assertFalse(s.State.load(self.state_path).enabled)

    def test_listeners_are_notified(self):
        c = self.controller(FakeBackend())
        seen = []
        c.listeners.append(lambda: seen.append(c.enabled))
        c.set_enabled(True)
        c.set_enabled(False)
        self.assertEqual(seen, [True, False])

    def test_corrupt_state_file_starts_fresh(self):
        self.state_path.parent.mkdir(parents=True)
        self.state_path.write_text("{not json")
        self.assertEqual(s.State.load(self.state_path), s.State())

    def test_autostart_entry(self):
        path = self.dir / "autostart" / "keepworking.desktop"
        self.assertFalse(s.autostart_enabled(path))
        s.set_autostart(True, path)
        text = path.read_text()
        self.assertIn("Exec=", text)
        self.assertIn("keepworking.py", text)
        self.assertTrue(s.autostart_enabled(path))
        s.set_autostart(False, path)
        self.assertFalse(s.autostart_enabled(path))

    def test_icons_exist_for_every_state(self):
        for name in ("keepworking-on", "keepworking-off", "keepworking-on-dark", "keepworking-off-dark"):
            self.assertTrue((s.ICON_DIR / f"{name}.svg").exists(), name)


if __name__ == "__main__":
    unittest.main()
