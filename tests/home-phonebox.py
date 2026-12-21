#!/usr/bin/env python3
import json
import os
import pathlib
import runpy
import stat
import tempfile
import unittest
from unittest import mock

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "scripts" / "system" / "phonebox-sync"


class PhoneBoxSyncTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="home-phonebox-")
        self.home = pathlib.Path(self.temp.name)
        self.config = self.home / ".config" / "PhoneBox" / "config.json"
        self.config.parent.mkdir(parents=True)
        self.original = b'{"discord":{"secret":"local"},"machine":true}\n'
        self.config.write_bytes(self.original)
        self.config.chmod(0o640)
        os.utime(self.config, (1_600_000_000, 1_600_000_000))

    def tearDown(self):
        self.temp.cleanup()

    def run_sync(self, replace=None, fsync=None):
        with (
            mock.patch.object(pathlib.Path, "home", return_value=self.home),
            mock.patch("subprocess.run"),
            mock.patch("os.replace", side_effect=replace or os.replace),
            mock.patch("os.fsync", side_effect=fsync or os.fsync),
        ):
            runpy.run_path(SCRIPT, run_name="__main__")

    def test_atomic_replace_preserves_mode_and_backup_metadata(self):
        events = []
        real_replace = os.replace
        real_fsync = os.fsync

        def replace(source, target):
            self.assertEqual(self.config.read_bytes(), self.original)
            self.assertEqual(pathlib.Path(source).parent, self.config.parent)
            self.assertEqual(pathlib.Path(target), self.config)
            events.append("replace")
            return real_replace(source, target)

        def fsync(fd):
            events.append("fsync")
            return real_fsync(fd)

        self.run_sync(replace=replace, fsync=fsync)

        self.assertEqual(events, ["fsync", "replace"])
        self.assertEqual(stat.S_IMODE(self.config.stat().st_mode), 0o640)
        backup = self.config.with_suffix(".json.bak")
        self.assertEqual(backup.read_bytes(), self.original)
        self.assertEqual(stat.S_IMODE(backup.stat().st_mode), 0o640)
        self.assertEqual(int(backup.stat().st_mtime), 1_600_000_000)
        self.assertEqual(json.loads(self.config.read_text())["machine"], True)
        self.assertFalse(list(self.config.parent.glob(".config.json.*.tmp")))

    def test_failed_replace_leaves_live_config_untouched(self):
        with self.assertRaisesRegex(OSError, "injected replace failure"):
            self.run_sync(replace=mock.Mock(side_effect=OSError("injected replace failure")))

        self.assertEqual(self.config.read_bytes(), self.original)
        self.assertEqual(stat.S_IMODE(self.config.stat().st_mode), 0o640)
        self.assertFalse(list(self.config.parent.glob(".config.json.*.tmp")))


if __name__ == "__main__":
    unittest.main()
