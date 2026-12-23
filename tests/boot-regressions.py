#!/usr/bin/env python3
import hashlib
import json
import os
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DETECT = ROOT / "scripts/system/detect-boot-entries.py"
CLEAN = ROOT / "scripts/system/clean-bootloaders.sh"
BOOT_NIX = ROOT / "modules/system/boot.nix"
ESP_TYPE = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"


def executable(path, text):
    path.write_text(text)
    path.chmod(0o755)


class BootRegressionTests(unittest.TestCase):
    def test_one_failed_esp_aborts_without_replacing_config(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            config = root / "limine.conf"
            original = (
                "/NixOS\n"
                "    protocol: linux\n"
                "# BEGIN auto-detected OS entries (scripts/system/detect-boot-entries.py)\n"
                "/Previous OS\n"
                "# END auto-detected OS entries\n"
            )
            config.write_text(original)

            good_esp = root / "good-esp"
            windows = good_esp / "EFI/Microsoft/Boot/bootmgfw.efi"
            windows.parent.mkdir(parents=True)
            windows.write_bytes(b"Windows")
            devices = {
                "blockdevices": [
                    {
                        "path": "/dev/mock-good",
                        "type": "part",
                        "fstype": "vfat",
                        "parttype": ESP_TYPE,
                        "partuuid": "11111111-1111-1111-1111-111111111111",
                        "label": "Good",
                        "mountpoints": [str(good_esp)],
                    },
                    {
                        "path": "/dev/mock-unreadable",
                        "type": "part",
                        "fstype": "vfat",
                        "parttype": ESP_TYPE,
                        "partuuid": "22222222-2222-2222-2222-222222222222",
                        "label": "Unreadable",
                        "mountpoints": [],
                    },
                ]
            }

            mocks = root / "bin"
            mocks.mkdir()
            executable(
                mocks / "lsblk",
                "#!/bin/sh\ncat <<'JSON'\n" + json.dumps(devices) + "\nJSON\n",
            )
            executable(mocks / "findmnt", "#!/bin/sh\nexit 1\n")
            executable(mocks / "mount", "#!/bin/sh\nexit 1\n")
            env = os.environ.copy()
            env["PATH"] = str(mocks) + os.pathsep + env["PATH"]

            result = subprocess.run(
                [sys.executable, str(DETECT), str(config)],
                env=env,
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )

            self.assertNotEqual(result.returncode, 0, result.stderr)
            self.assertEqual(config.read_text(), original)

    def test_cleanup_preserves_other_disks_and_backs_up_older_limine(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            esp = root / "esp"
            limine = esp / "EFI/limine/BOOTX64.EFI"
            fallback = esp / "EFI/BOOT/BOOTX64.EFI"
            limine.parent.mkdir(parents=True)
            fallback.parent.mkdir(parents=True)
            limine.write_bytes(b"new Limine")
            fallback.write_bytes(b"older Limine")

            current = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
            other = "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb"
            firmware = (
                "BootCurrent: 0001\n"
                "BootOrder: 0002,0003,0004,0005,0001\n"
                f"Boot0001* Limine\tHD(1,GPT,{current})/File(\\EFI\\limine\\BOOTX64.EFI)\n"
                f"Boot0002* GRUB\tHD(1,GPT,{other})/File(\\EFI\\grub\\grubx64.efi)\n"
                f"Boot0003* Linux Boot Manager\tHD(1,GPT,{other})/File(\\EFI\\systemd\\systemd-bootx64.efi)\n"
                f"Boot0004* GRUB\tHD(1,GPT,{current})/File(\\EFI\\grub\\grubx64.efi)\n"
                f"Boot0005* Linux Boot Manager\tHD(1,GPT,{current})/File(\\EFI\\systemd\\systemd-bootx64.efi)\n"
            )

            mocks = root / "bin"
            mocks.mkdir()
            efibootmgr = mocks / "efibootmgr"
            executable(efibootmgr, "#!/bin/sh\ncat <<'EOF'\n" + firmware + "EOF\n")
            executable(
                mocks / "findmnt",
                f"#!/bin/sh\ncase \"$*\" in *PARTUUID*) echo {current} ;; *) echo /dev/mock-current ;; esac\n",
            )
            # nixos-install's chroot has no udev database, so lsblk prints
            # nothing there; clean-bootloaders.sh must not depend on it.
            executable(mocks / "lsblk", "#!/bin/sh\nexit 0\n")
            env = os.environ.copy()
            env["PATH"] = str(mocks) + os.pathsep + env["PATH"]
            env["ESP_DIR"] = str(esp)
            env["EFIBOOTMGR"] = str(efibootmgr)

            result = subprocess.run(
                ["bash", str(CLEAN), "--remove-systemd-boot"],
                env=env,
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(f"back up {fallback} ->", result.stdout)
            self.assertIn("remove firmware entry Boot0004 (GRUB)", result.stdout)
            self.assertIn("remove firmware entry Boot0005 (systemd-boot)", result.stdout)
            self.assertNotIn("remove firmware entry Boot0002", result.stdout)
            self.assertNotIn("remove firmware entry Boot0003", result.stdout)
            self.assertIn("set BootOrder to 0001,0002,0003", result.stdout)

    def test_secure_boot_verification_precedes_unignored_cleanup(self):
        text = BOOT_NIX.read_text()
        self.assertIn("lib.optionalString config.my.boot.secureBoot", text)
        self.assertIn("CONFIG_B2SUM_SIGNATURE", text)
        self.assertIn('"verify", "--json"', text)
        self.assertIn('"is_signed"', text)
        self.assertIn("ESP_PATH=${efiMountPoint}", text)
        self.assertLess(text.index("ESP_PATH=${efiMountPoint}"), text.index('"verify", "--json"'))
        self.assertLess(text.index("CONFIG_B2SUM_SIGNATURE"), text.index("clean-bootloaders.sh"))
        self.assertNotIn("--apply --remove-systemd-boot --quiet || true", text)
        self.assertIn("lib.optionalString (!config.my.boot.secureBoot)", text)

        lines = text.splitlines()
        start = next(i for i, line in enumerate(lines) if "<<'PY'" in line) + 1
        end = next(i for i in range(start, len(lines)) if lines[i].strip() == "PY")
        guard = textwrap.dedent("\n".join(lines[start:end])) + "\n"
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            config = root / "limine.conf"
            loader = root / "BOOTX64.EFI"
            sbctl = root / "sbctl"
            config.write_bytes(b"config\n")
            checksum = hashlib.blake2b(config.read_bytes().strip()).hexdigest()
            loader.write_bytes(b"image++CONFIG_B2SUM_SIGNATURE++" + checksum.encode())
            original_image = loader.read_bytes()

            def run_guard():
                return subprocess.run(
                    [sys.executable, "-c", guard, str(sbctl), str(loader), str(config)],
                    text=True,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                    check=False,
                )

            executable(sbctl, "#!/bin/sh\necho '[{\"is_signed\":1}]'\n")
            self.assertEqual(run_guard().returncode, 0)
            executable(sbctl, "#!/bin/sh\necho '[{\"is_signed\":0}]'\n")
            self.assertNotEqual(run_guard().returncode, 0)
            config.write_bytes(b"different config\n")
            self.assertNotEqual(run_guard().returncode, 0)
            self.assertEqual(loader.read_bytes(), original_image)

    def test_inactive_limine_entry_is_recognised(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            esp = root / "esp"
            limine = esp / "EFI/limine/BOOTX64.EFI"
            limine.parent.mkdir(parents=True)
            limine.write_bytes(b"new Limine")

            current = "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa"
            firmware = (
                "BootCurrent: 0001\n"
                "BootOrder: 0001\n"
                f"Boot0001  Limine\tHD(1,GPT,{current})/File(\\EFI\\limine\\BOOTX64.EFI)\n"
            )
            mocks = root / "bin"
            mocks.mkdir()
            efibootmgr = mocks / "efibootmgr"
            executable(efibootmgr, "#!/bin/sh\ncat <<'EOF'\n" + firmware + "EOF\n")
            executable(
                mocks / "findmnt",
                f"#!/bin/sh\ncase \"$*\" in *PARTUUID*) echo {current} ;; *) echo /dev/mock-current ;; esac\n",
            )
            executable(mocks / "lsblk", "#!/bin/sh\nexit 0\n")
            env = os.environ.copy()
            env["PATH"] = str(mocks) + os.pathsep + env["PATH"]
            env["ESP_DIR"] = str(esp)
            env["EFIBOOTMGR"] = str(efibootmgr)

            result = subprocess.run(
                ["bash", str(CLEAN)],
                env=env,
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )

            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("Limine entry: Boot0001", result.stdout)


if __name__ == "__main__":
    unittest.main()
