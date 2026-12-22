#!/usr/bin/env python3
"""Append auto-detected OS entries to the NixOS Limine config.

Run as root by boot.loader.limine.extraInstallCommands. It scans every EFI
System Partition on every attached disk, mounts it read-only, and appends
chainload entries for Windows, CachyOS/other Limine, systemd-boot, GRUB,
rEFInd, UKIs, and a generic EFI/BOOT fallback.

The NixOS ESP is skipped so we do not chainload ourselves. Windows on the
NixOS ESP is still detected, because Windows often shares the ESP.

Entries use the GPT partition UUID, so they work regardless of disk order or
partition number. No other-OS password is needed; the scan is read-only.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ESP_TYPE = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b"
BEGIN = "# BEGIN auto-detected OS entries (scripts/system/detect-boot-entries.py)"
END = "# END auto-detected OS entries"


def run(cmd):
    return subprocess.run(
        cmd,
        check=True,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )


def findmnt_source(target):
    try:
        out = run(["findmnt", "-no", "SOURCE", "--target", target]).stdout.strip()
        return out or None
    except Exception:
        return None


def flatten(devices):
    for dev in devices:
        if dev.get("type") == "part":
            yield dev
        yield from flatten(dev.get("children") or [])


def sanitize(name):
    name = re.sub(r"[\x00-\x1f/]+", " ", str(name or "")).strip()
    return name[:60] or "UEFI OS"


def limine_name(root):
    for rel in ("limine.conf", "EFI/limine/limine.conf"):
        path = root / rel
        try:
            text = path.read_text(errors="ignore")
        except Exception:
            continue
        for line in text.splitlines()[:200]:
            match = re.match(r"^\s*/?\+([^\n]+)", line)
            if match:
                return sanitize(match.group(1).strip())
        for line in text.splitlines()[:200]:
            match = re.match(r"^\s*interface_branding:\s*(.+)$", line)
            if match:
                return sanitize(match.group(1).strip())
    return None


def mount_esp(part):
    for mountpoint in part.get("mountpoints") or []:
        if mountpoint and Path(mountpoint).is_dir():
            return Path(mountpoint), False

    try:
        mount_dir = Path(tempfile.mkdtemp(prefix="limine-detect-", dir="/run"))
    except Exception:
        mount_dir = Path(tempfile.mkdtemp(prefix="limine-detect-"))

    try:
        run([
            "mount",
            "-t", "vfat",
            "-o", "ro,nosuid,nodev,noexec,utf8",
            part["path"],
            str(mount_dir),
        ])
        return mount_dir, True
    except Exception as exc:
        shutil.rmtree(mount_dir, ignore_errors=True)
        raise RuntimeError(f"could not mount {part['path']}: {exc}") from exc


def main(config_path):
    config = Path(config_path)
    if not config.exists():
        raise FileNotFoundError(f"{config} does not exist")

    boot_source = findmnt_source("/boot")
    try:
        devices = json.loads(
            run([
                "lsblk", "-J", "-o",
                "NAME,PATH,TYPE,FSTYPE,PARTTYPE,PARTUUID,LABEL,MOUNTPOINTS",
            ]).stdout
        ).get("blockdevices", [])
    except Exception as exc:
        raise RuntimeError(f"lsblk failed: {exc}") from exc

    parts = list(flatten(devices))
    nixos_partuuid = None
    if boot_source:
        boot_real = os.path.realpath(boot_source)
        for part in parts:
            if os.path.realpath(part.get("path", "")) == boot_real:
                nixos_partuuid = part.get("partuuid")
                break
    if not nixos_partuuid:
        try:
            nixos_partuuid = run(
                ["findmnt", "-no", "PARTUUID", "--target", "/boot"]
            ).stdout.strip() or None
        except Exception:
            pass

    mounted_here = []
    entries = []
    used_names = set()

    def add(name, partuuid, rel):
        nonlocal entries, used_names
        if not partuuid:
            return
        rel = str(rel).lstrip("/")
        base = sanitize(name)
        unique = base
        if unique in used_names:
            label = f"{partuuid[:8]}"
            unique = f"{base} ({label})"
            counter = 2
            while unique in used_names:
                unique = f"{base} ({label}-{counter})"
                counter += 1
        used_names.add(unique)
        entries.append(
            f"/{unique}\n"
            f"    protocol: efi\n"
            f"    path: guid({partuuid}):/{rel}"
        )

    try:
        for part in parts:
            if part.get("type") != "part":
                continue
            if (part.get("fstype") or "").lower() != "vfat":
                continue
            if (part.get("parttype") or "").lower() != ESP_TYPE:
                continue

            root, mounted_by_us = mount_esp(part)
            if mounted_by_us:
                mounted_here.append(root)

            try:
                partuuid = part.get("partuuid")
                is_nixos = bool(
                    nixos_partuuid and partuuid and partuuid.lower() == nixos_partuuid.lower()
                )
                if not nixos_partuuid:
                    is_nixos = "/boot" in (part.get("mountpoints") or [])
                label = sanitize(part.get("label") or "")
                short = (partuuid or "unknown")[:8]

                # Windows is checked even on the NixOS ESP.
                specific = False
                if (root / "EFI/Microsoft/Boot/bootmgfw.efi").is_file():
                    add("Windows", partuuid, "EFI/Microsoft/Boot/bootmgfw.efi")
                    specific = True

                if is_nixos:
                    continue

                limine_bin = root / "EFI/limine/limine_x64.efi"
                if limine_bin.is_file():
                    add(limine_name(root) or label or f"Limine ({short})", partuuid, limine_bin.relative_to(root))
                    specific = True

                systemd_boot = root / "EFI/systemd/systemd-bootx64.efi"
                if systemd_boot.is_file():
                    add(label or "Linux Boot Manager", partuuid, systemd_boot.relative_to(root))
                    specific = True

                for grub in ("EFI/grub/grubx64.efi", "EFI/GRUB/GRUBX64.EFI"):
                    grub_path = root / grub
                    if grub_path.is_file():
                        add(label or "GRUB", partuuid, grub_path.relative_to(root))
                        specific = True
                        break

                refind = root / "EFI/refind/refind_x64.efi"
                if refind.is_file():
                    add("rEFInd", partuuid, refind.relative_to(root))
                    specific = True

                for uki in sorted((root / "EFI/Linux").glob("*.efi")):
                    add(uki.stem, partuuid, uki.relative_to(root))
                    specific = True

                if not specific and (root / "EFI/BOOT/BOOTX64.EFI").is_file():
                    add(label or f"UEFI OS ({short})", partuuid, "EFI/BOOT/BOOTX64.EFI")
            finally:
                for mount_dir in mounted_here:
                    try:
                        run(["umount", str(mount_dir)])
                    except Exception:
                        pass
                mounted_here.clear()
    finally:
        for mount_dir in mounted_here:
            try:
                run(["umount", str(mount_dir)])
            except Exception:
                pass

    text = config.read_text(errors="ignore")
    text = re.sub(
        re.escape(BEGIN) + r".*?" + re.escape(END) + r"\s*",
        "",
        text,
        flags=re.S,
    ).rstrip()

    if entries:
        text = text + "\n\n" + BEGIN + "\n" + "\n".join(entries) + "\n" + END
        print("detect-boot-entries: added " + ", ".join(
            entry.splitlines()[0].lstrip("/") for entry in entries
        ))
    else:
        print("detect-boot-entries: no other bootable systems found")

    tmp_fd, tmp_name = tempfile.mkstemp(
        dir=config.parent, prefix=f".{config.name}."
    )
    tmp = Path(tmp_name)
    try:
        with os.fdopen(tmp_fd, "w") as file:
            file.write(text + "\n")
        os.chmod(tmp, 0o644)
        os.replace(tmp, config)
    finally:
        tmp.unlink(missing_ok=True)


if __name__ == "__main__":
    config_path = sys.argv[1] if len(sys.argv) > 1 else "/boot/limine/limine.conf"
    try:
        main(config_path)
    except Exception as exc:
        print(f"detect-boot-entries: {exc}", file=sys.stderr)
        sys.exit(1)
