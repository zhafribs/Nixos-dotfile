#!/usr/bin/env python3
"""Render the Noctalia Greeter greeter.toml from the Nix base plus the session's
per-output refresh rates.

    greeter-config.py BASE OUT USER GROUP STATE

BASE is the store-rendered declarative settings (keyboard, cursor, session).
STATE is the live Umbriel outputs link (~/.config/umbriel/umbriel-outputs.toml);
its [output.<connector>] modes carry the resolution/refresh the session picked
via the Noctalia monitor widget, Umbriel Settings or Niri Displays. The greeter
gets the same refresh rates so logging in does not re-mode the display. With no
mode pinned, or when BASE already sets output.refresh_rate explicitly, BASE is
written unchanged (the greeter keeps each display's EDID preferred mode).
"""
from __future__ import annotations

import grp
import os
import pwd
import re
import sys
import tempfile
import tomllib
from pathlib import Path

MODE_REFRESH = re.compile(r"@([0-9]+(?:\.[0-9]+)?)")


def state_file(link):
    """Prefer the machine-local outputs state; fall back to its tracked seed."""
    path = Path(link)
    if path.exists():
        return path
    seed = Path(os.path.realpath(path)).with_name("outputs.toml")
    return seed if seed.exists() else None


def session_refresh(path):
    with path.open("rb") as file:
        data = tomllib.load(file)
    rates = []
    outputs = data.get("output")
    if not isinstance(outputs, dict):
        return ""
    for name in sorted(outputs):
        entry = outputs[name]
        if not isinstance(entry, dict):
            continue
        match = MODE_REFRESH.search(str(entry.get("mode", "")))
        if match:
            rates.append(f"{name}:{match.group(1)}")
    return "; ".join(rates)


def render(base_text, rate):
    if not rate:
        return base_text
    base = tomllib.loads(base_text)
    if (base.get("output") or {}).get("refresh_rate") is not None:
        return base_text  # explicit pin in Nix wins over the session mode
    line = f'refresh_rate = "{rate}"'
    lines = base_text.splitlines()
    for index, text in enumerate(lines):
        if text.strip() == "[output]":
            lines.insert(index + 1, line)
            return "\n".join(lines) + "\n"
    return base_text.rstrip() + f"\n\n[output]\n{line}\n"


def main():
    if len(sys.argv) != 6:
        raise SystemExit(__doc__)
    base_path, out_path, user, group, state_path = sys.argv[1:6]
    base_text = Path(base_path).read_text(encoding="utf-8")
    text = base_text
    try:
        state = state_file(state_path)
        if state is not None:
            text = render(base_text, session_refresh(state))
        tomllib.loads(text)  # never install a config the greeter would reject
    except Exception as exc:  # noqa: BLE001 - keep the base settings on any error
        print(f"greeter-config: keeping base settings ({exc})", file=sys.stderr)
        text = base_text

    out = Path(out_path)
    created = not out.parent.exists()
    out.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{out.name}.", dir=out.parent)
    tmp = Path(tmp_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as file:
            file.write(text)
            file.flush()
            os.fsync(file.fileno())
        os.chmod(tmp, 0o644)
        try:
            uid = pwd.getpwnam(user).pw_uid
            gid = grp.getgrnam(group).gr_gid
            os.chown(tmp, uid, gid)
            if created:
                os.chmod(out.parent, 0o750)
                os.chown(out.parent, uid, gid)
        except (KeyError, PermissionError) as exc:
            print(f"greeter-config: could not set owner: {exc}", file=sys.stderr)
        os.replace(tmp, out)
    finally:
        tmp.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
