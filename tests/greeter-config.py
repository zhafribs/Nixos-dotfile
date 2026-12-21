#!/usr/bin/env python3
import grp
import os
import pwd
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts/system/greeter-config.py"


class GreeterConfigTests(unittest.TestCase):
    def test_predictable_tmp_symlink_is_not_followed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            out_dir = root / "lib"
            out_dir.mkdir()
            out = out_dir / "greeter.toml"
            base = root / "base.toml"
            base.write_text("[output]\n")
            victim = root / "victim"
            victim.write_text("original\n")
            (out_dir / "greeter.toml.tmp").symlink_to(victim)
            user = pwd.getpwuid(os.getuid()).pw_name
            group = grp.getgrgid(os.getgid()).gr_name

            result = subprocess.run(
                [
                    sys.executable,
                    str(SCRIPT),
                    str(base),
                    str(out),
                    user,
                    group,
                    str(root / "missing-outputs.toml"),
                ],
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(victim.read_text(), "original\n")
            self.assertFalse(out.is_symlink())
            self.assertIn("[output]", out.read_text())


if __name__ == "__main__":
    unittest.main()
