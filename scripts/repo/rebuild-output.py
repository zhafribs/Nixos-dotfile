#!/usr/bin/env python3
"""Pretty-print the raw output of rebuild/update/activate.sh.

The fish `rebuild` and `update` functions still tee the raw output to last.log
(for `fix`); this script only formats what is shown in the terminal. Pass a
file path to preview a saved log without rebuilding.
"""
from __future__ import annotations

import argparse
import io
import os
import re
import signal
import sys
import textwrap
import time

RESET = "\x1b[0m"
STYLES = {
    "title": "1;38;2;180;190;254",
    "bold": "1;38;2;205;214;244",
    "text": "38;2;205;214;244",
    "muted": "38;2;127;132;156",
    "blue": "38;2;137;180;250",
    "green": "38;2;166;227;161",
    "yellow": "38;2;249;226;175",
    "red": "38;2;243;139;168",
    "teal": "38;2;148;226;213",
    "border": "38;2;88;91;112",
}
ANSI_RE = re.compile(r"\x1b\[[0-9;]*m")


def format_duration(seconds):
    seconds = max(0, round(seconds))
    if seconds < 60:
        return f"{seconds}s"
    minutes, seconds = divmod(seconds, 60)
    return f"{minutes}m {seconds:02d}s"


def short_generation(path):
    match = re.search(r"/nix/store/([a-z0-9]+)-", path)
    return match.group(1)[:8] if match else path


class Formatter:
    def __init__(self, out, color=False, interactive=False, preview=False):
        self.out = out
        self.color = color
        self.interactive = interactive
        self.preview = preview
        self.phase = "pre"
        self.host = ""
        self.profile = ""
        self.generation = ""
        self.build_active = False
        self.build_start = None
        self.build_planned = 0
        self.build_done = 0
        self.fetch_done = 0
        self.boot_cleaned = False
        self.next_boot = False
        self.activated = False
        self.reboot_hint = False
        self.reboot_required = False
        self.saw_error = False
        self.skills_section = False
        self.skills_seen = 0
        self.update_started = False
        self.mode_label = "Rebuild"
        self.input_continuation = False
        self.eval_warning_lines = None
        self.seen_eval_warnings = set()
        self._status = False
        self._has_output = False
        self._last_blank = False

    def paint(self, style, text):
        if not self.color or not text:
            return text
        return f"\x1b[{STYLES[style]}m{text}{RESET}"

    def detail(self, icon, text, style="green"):
        self.emit(
            "    " + self.paint(style, icon) + " " + self.paint("text", text)
        )

    def status(self, text):
        if not self.interactive:
            return
        self.out.write("\r\x1b[2K" + self.paint("muted", "    ⋯ " + text))
        self.out.flush()
        self._status = True

    def clear_status(self):
        if self._status:
            self.out.write("\r\x1b[2K")
            self.out.flush()
            self._status = False

    def emit(self, text=""):
        self.clear_status()
        self.out.write(text + "\n")
        self.out.flush()
        self._has_output = True
        self._last_blank = False

    def blank(self):
        self.clear_status()
        if self._has_output and not self._last_blank:
            self.out.write("\n")
            self.out.flush()
        self._last_blank = True

    def box(self, title, rows, style="title"):
        self.blank()
        plain = [ANSI_RE.sub("", row) for row in rows]
        width = max(
            62,
            max((len(row) for row in plain), default=0) + 5,
            len(title) + 10,
        )
        self.emit(
            "  "
            + self.paint("border", "╭─ ")
            + self.paint(style, title)
            + " "
            + self.paint("border", "─" * (width - 5 - len(title)) + "╮")
        )
        for row, plain_row in zip(rows, plain):
            pad = max(width - 3 - len(plain_row), 1)
            self.emit(
                "  "
                + self.paint("border", "│")
                + " "
                + row
                + " " * pad
                + self.paint("border", "│")
            )
        self.emit("  " + self.paint("border", "╰" + "─" * (width - 2) + "╯"))

    def section(self, title):
        self.blank()
        self.emit("  " + self.paint("blue", "●") + " " + self.paint("bold", title))

    def start_update(self):
        if self.update_started:
            return
        self.update_started = True
        self.mode_label = "Update"
        self.section("Updating inputs")

    def warning(self, text):
        self.emit("  " + self.paint("yellow", "!") + " " + self.paint("yellow", text))

    def flush_eval_warning(self):
        if self.eval_warning_lines is None:
            return
        text = " ".join(self.eval_warning_lines).strip()
        self.eval_warning_lines = None
        text = re.sub(r"^evaluation warning:\s*", "", text)
        if not text or text in self.seen_eval_warnings:
            return
        self.seen_eval_warnings.add(text)
        chunks = textwrap.wrap(text, width=76)
        self.emit("  " + self.paint("yellow", "!") + " " + self.paint("yellow", chunks[0]))
        for chunk in chunks[1:]:
            self.emit("    " + self.paint("yellow", chunk))

    def error(self, text):
        self.saw_error = True
        self.emit("  " + self.paint("red", "✕") + " " + self.paint("red", text))

    def note(self, text):
        self.emit("    " + self.paint("muted", "• " + text))

    def start_build(self):
        if self.build_active:
            return
        self.build_active = True
        self.build_start = None if self.preview else time.monotonic()
        self.build_planned = 0
        self.build_done = 0
        self.fetch_done = 0
        self.phase = "build"
        self.section("Building system")

    def finish_build(self):
        if not self.build_active:
            return
        self.clear_status()
        parts = []
        if self.build_done:
            noun = "derivation" if self.build_done == 1 else "derivations"
            parts.append(f"Built {self.build_done} {noun}")
        if self.fetch_done:
            noun = "path" if self.fetch_done == 1 else "paths"
            parts.append(f"Fetched {self.fetch_done} {noun}")
        text = " · ".join(parts) if parts else "System closure is already up to date"
        if self.build_start is not None:
            elapsed = time.monotonic() - self.build_start
            if elapsed >= 0.05:
                text += f" · {format_duration(elapsed)}"
        self.detail("✓", text)
        self.build_active = False
        self.build_start = None

    def start_activation(self):
        if self.phase == "activate":
            return
        self.finish_build()
        self.phase = "activate"
        self.section("Activating system")

    def start_services(self):
        if self.skills_section:
            return
        self.skills_section = True
        self.section("Syncing local services")

    def feed(self, raw_line):
        raw_line = raw_line.rstrip("\r\n")
        line = raw_line.strip()
        if self.eval_warning_lines is not None:
            if not line:
                return
            if raw_line[:1].isspace():
                self.eval_warning_lines.append(line)
                return
            self.flush_eval_warning()
        if not line:
            return
        if line.startswith("evaluation warning:"):
            self.eval_warning_lines = [line]
            return
        if re.match(r"^unpacking '.*' into the Git cache\.\.\.$", line):
            return

        if self.input_continuation:
            if line.startswith("'") or line.startswith("→ ") or line.startswith("follows "):
                style = "green" if line.startswith("→ ") else "muted"
                self.emit("      " + self.paint(style, line))
                if line.startswith("→ "):
                    self.input_continuation = False
                return
            self.input_continuation = False

        if line.startswith("warning:"):
            self.warning(line[len("warning:"):].strip())
            return
        if line.startswith("error:"):
            self.error(line[len("error:"):].strip())
            return
        if line.startswith("note:"):
            self.note(line[len("note:"):].strip())
            return

        if line.startswith(("PhoneBox update skipped:", "MailCraft update skipped:")):
            self.start_update()
            self.detail("•", line, "muted")
            return

        if line.startswith(("PhoneBox update failed:", "MailCraft update failed:")):
            self.start_update()
            self.error(line)
            return

        match = re.match(r"^(PhoneBox agent|MailCraft) is already (\S+)\.$", line)
        if match:
            self.start_update()
            self.detail("✓", f"{match.group(1)} already {match.group(2)}")
            return

        match = re.match(
            r"^Updating (PhoneBox agent|MailCraft) (\S+) -> (\S+) \.\.\.$", line
        )
        if match:
            self.start_update()
            self.detail(
                "↻",
                f"{match.group(1)} {match.group(2)} → {match.group(3)}",
                "teal",
            )
            return

        match = re.match(
            r"^Updated .*/(phonebox-agent|mailcraft)/default\.nix; rebuild to apply\.$",
            line,
        )
        if match:
            self.start_update()
            name = "PhoneBox agent" if match.group(1) == "phonebox-agent" else "MailCraft"
            self.detail("✓", f"{name} updated")
            return

        match = re.match(r"^• (Updated|Added|Removed|Moved) input '([^']+)':$", line)
        if match:
            self.start_update()
            self.detail("↻", f"Input {match.group(1).lower()} · {match.group(2)}", "teal")
            self.input_continuation = True
            return

        match = re.match(
            r"^Activating host '([^']+)' \(profile: ([^)]+)\) \.\.\.$", line
        )
        if match:
            self.host, self.profile = match.groups()
            self.box(
                self.mode_label,
                [
                    f" {self.paint('muted', 'Host'.ljust(9))} {self.paint('bold', self.host)}",
                    f" {self.paint('muted', 'Profile'.ljust(9))} {self.paint('text', self.profile)}",
                ],
            )
            return

        if line == "building the system configuration...":
            self.start_build()
            return

        match = re.match(r"^(?:these (\d+) derivations|this derivation) will be built:$", line)
        if match:
            self.build_planned = int(match.group(1) or 1)
            count = self.build_planned
            noun = "derivation" if count == 1 else "derivations"
            self.detail("•", f"{count} {noun} queued", "muted")
            return

        match = re.match(r"^these (\d+) paths will be fetched", line)
        if match:
            count = int(match.group(1))
            noun = "path" if count == 1 else "paths"
            self.detail("•", f"{count} {noun} to fetch", "muted")
            return

        if re.match(r"^/nix/store/\S+(?:\.drv)?$", line):
            return

        if line.startswith("building '/nix/store/"):
            match = re.search(r"building '/nix/store/[a-z0-9]+-([^']+)\.drv'", line)
            self.build_done += 1
            name = match.group(1) if match else "derivation"
            total = f"/{self.build_planned}" if self.build_planned else ""
            self.status(f"Building {self.build_done}{total} · {name}")
            return

        if line.startswith("copying path '/nix/store/"):
            self.fetch_done += 1
            self.status(f"Fetching {self.fetch_done}")
            return

        if re.match(r"^(Starting|Started) \[systemd-run\]", line):
            self.start_activation()
            return

        if line.startswith("Checking switch inhibitors"):
            self.start_activation()
            self.detail("✓", "Switch inhibitors checked")
            return

        if line == "Config file BLAKE2B successfully enrolled.":
            self.start_activation()
            self.detail("✓", "Limine config enrolled")
            return

        match = re.match(r"^✓ Signed (.+)$", line)
        if match:
            self.start_activation()
            self.detail("✓", f"Bootloader signed · {match.group(1)}")
            return

        if line.startswith("cleaning /boot/limine/"):
            self.boot_cleaned = True
            return

        if line == "signing limine...":
            self.start_activation()
            self.detail("✓", "Limine signed")
            return

        if line == "removing unused boot files...":
            if self.boot_cleaned:
                self.start_activation()
                self.detail("✓", "Old boot files cleaned")
            return

        if line.startswith("switching to system configuration "):
            self.start_activation()
            return

        if line in ("activating the configuration...", "setting up /etc..."):
            self.start_activation()
            return

        if line.startswith("reloading user units for "):
            self.start_activation()
            self.detail("✓", "Reloaded user services")
            return

        match = re.match(r"^starting the following units: (.+)$", line)
        if match:
            self.start_activation()
            self.detail("+", f"Started units · {match.group(1)}", "teal")
            return

        match = re.match(r"^stopping the following units: (.+)$", line)
        if match:
            self.start_activation()
            self.detail("↻", f"Stopped units · {match.group(1)}", "teal")
            return

        match = re.match(r"^reloading the following (?:user )?units: (.+)$", line)
        if match:
            self.start_activation()
            self.detail("↻", f"Reloaded units · {match.group(1)}", "teal")
            return

        match = re.match(
            r"^NOT restarting the following (?:changed |user )?units: (.+)$", line
        )
        if match:
            self.start_activation()
            self.detail("•", f"Not restarted · {match.group(1)}", "muted")
            return

        match = re.match(
            r"^restarting the following (?:changed |user )?units: (.+)$", line
        )
        if match:
            self.start_activation()
            self.detail("↻", f"Restarted units · {match.group(1)}", "teal")
            return

        match = re.match(r"^restarting (.+)$", line)
        if match:
            self.start_activation()
            self.detail("↻", f"Restarted {match.group(1)}", "teal")
            return

        match = re.match(r"^the following new units were started: (.+)$", line)
        if match:
            self.start_activation()
            self.detail("+", f"Started units · {match.group(1)}", "teal")
            return

        if line.startswith("finished switching to system configuration "):
            return

        if line.startswith("nixos-rebuild-switch-to-configuration.service: "):
            return

        if line == "Critical system services changed; installing for the next boot instead ...":
            self.next_boot = True
            self.detail("!", "Critical services changed · installing for next boot", "yellow")
            return

        match = re.match(r"^Done\. The new configuration is (.+)$", line)
        if match:
            self.start_activation()
            self.generation = short_generation(match.group(1))
            if self.next_boot:
                self.detail("✓", f"Generation installed · {self.generation}")
            else:
                self.detail("✓", f"Switched to generation · {self.generation}")
            return

        if line == "Reboot to apply the new generation: sudo reboot":
            self.reboot_required = True
            return

        if re.match(r"^(Updating|Cloning) .+$", line):
            self.start_services()
            self.skills_seen += 1
            self.status(f"Updating OpenCode skills · {self.skills_seen} repos")
            return

        if line.startswith("upstream diverged; resetting clean checkout"):
            self.start_services()
            self.detail("↻", "Reset diverged skill checkout", "yellow")
            return

        if line in (
            "OpenCode skill repositories are up to date.",
            "OpenCode skill repositories are installed.",
        ):
            self.start_services()
            suffix = f" · {self.skills_seen} repos" if self.skills_seen else ""
            self.detail("✓", f"OpenCode skills up to date{suffix}")
            self.skills_seen = 0
            return

        if line in (
            "OpenCode skills missing; installing them now.",
            "OpenCode skills are installed.",
        ):
            self.start_services()
            self.detail("✓", "OpenCode skills ready")
            return

        if line == "PhoneBox settings synced.":
            self.start_services()
            self.detail("✓", "PhoneBox settings synced")
            return

        if line == "PhoneBox config not found; pair PhoneBox once, then run this again.":
            self.start_services()
            self.detail("•", "PhoneBox not configured · skipped", "muted")
            return

        match = re.match(r"^Activated host '([^']+)'\.$", line)
        if match:
            self.host = match.group(1)
            self.activated = True
            return

        if line == "Reboot if the kernel or GPU driver changed:":
            self.reboot_hint = True
            return

        if line == "sudo reboot":
            return

        if self.phase == "pre":
            self.emit("  " + self.paint("text", line))
        else:
            self.emit("    " + raw_line)

    def finish(self):
        self.flush_eval_warning()
        self.clear_status()
        if self.activated:
            rows = [f" {self.paint('green', '✓')} {self.paint('bold', self.host + ' activated')}"]
            if self.generation:
                rows.append(
                    f" {self.paint('blue', '●')} {self.paint('muted', 'generation')} "
                    + self.paint('text', self.generation)
                )
            if self.reboot_hint:
                rows.append("")
                rows.append(
                    f" {self.paint('teal', '↻')} {self.paint('text', 'Reboot if the kernel or GPU driver changed')}"
                )
                rows.append(f"   {self.paint('muted', 'sudo reboot')}")
            self.box(f"{self.mode_label} complete", rows, "green")
        elif self.reboot_required:
            rows = [
                f" {self.paint('yellow', '!')} {self.paint('text', 'Critical system services changed')}",
                f" {self.paint('green', '✓')} {self.paint('text', 'Generation installed for next boot')}",
                "",
                f" {self.paint('teal', '↻')} {self.paint('text', 'Reboot to apply it')}",
                f"   {self.paint('muted', 'sudo reboot')}",
            ]
            self.box("Reboot required", rows, "yellow")
        else:
            rows = [
                f" {self.paint('red', '✕')} {self.paint('text', f'{self.mode_label} did not complete')}",
                f" {self.paint('muted', 'log ')} ~/.cache/nixos-btw/last.log",
                f" {self.paint('muted', 'next')} fix",
            ]
            self.box(f"{self.mode_label} failed", rows, "red")

    def run(self, stream):
        for line in stream:
            self.feed(line)
        self.finish()


def run_self_test():
    sample = """warning: example warning
Activating host 'demo' (profile: demo-profile) ...
building the system configuration...
these 2 derivations will be built:
  /nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-demo-one.drv
  /nix/store/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb-demo-two.drv
building '/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-demo-one.drv'...
building '/nix/store/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb-demo-two.drv'...
Starting [systemd-run] /nix/store/demo/bin/switch-to-configuration switch...
Started [systemd-run] /nix/store/demo/bin/switch-to-configuration switch.
Checking switch inhibitors... done
✓ Signed /boot/efi/limine/BOOTX64.EFI
switching to system configuration /nix/store/cccccccccccccccccccccccccccccccc-demo-system
activating the configuration...
setting up /etc...
reloading user units for demo...
restarting the following user units: nixos-activation.service
the following new units were started: demo.service
nixos-rebuild-switch-to-configuration.service: Deactivated successfully.
Done. The new configuration is /nix/store/cccccccccccccccccccccccccccccccc-demo-system
Updating alpha
Updating beta
OpenCode skill repositories are up to date.
PhoneBox settings synced.
Activated host 'demo'.
Reboot if the kernel or GPU driver changed:
    sudo reboot
"""
    out = io.StringIO()
    Formatter(out, preview=True).run(io.StringIO(sample))
    text = out.getvalue()
    for expected in (
        "Rebuild",
        "demo-profile",
        "Built 2 derivations",
        "Switched to generation · cccccccc",
        "OpenCode skills up to date · 2 repos",
        "PhoneBox settings synced",
        "Rebuild complete",
        "sudo reboot",
    ):
        assert expected in text, f"missing {expected!r} in:\n{text}"
    for unwanted in (
        "building '/nix/store/",
        "these 2 derivations",
        "Updating alpha",
        "nixos-rebuild-switch-to-configuration",
    ):
        assert unwanted not in text, f"unexpected {unwanted!r} in:\n{text}"

    out = io.StringIO()
    Formatter(out, preview=True).run(
        io.StringIO(
            "Activating host 'demo' (profile: demo-profile) ...\n"
            "building the system configuration...\nerror: boom\n"
        )
    )
    failed = out.getvalue()
    assert "Rebuild failed" in failed and "boom" in failed, failed

    update_sample = """PhoneBox agent is already 0.13.0.
Updating MailCraft 0.1.0 -> 0.2.0 ...
Updated /home/demo/nixos-btw/pkgs/mailcraft/default.nix; rebuild to apply.
unpacking 'github:example/repo/abc' into the Git cache...
warning: Git tree '/home/demo/nixos-btw' is dirty
• Updated input 'nixpkgs':
    'github:NixOS/nixpkgs/aaaa' (2026-01-01)
  → 'github:NixOS/nixpkgs/bbbb' (2026-02-01)
• Added input 'foo':
  follows 'bar'
Activating host 'demo' (profile: demo-profile) ...
building the system configuration...
evaluation warning: You are using different Stylix and NixOS versions. This is
                    likely to cause errors and unexpected behavior.
evaluation warning: You are using different Stylix and NixOS versions. This is
                    likely to cause errors and unexpected behavior.
building '/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-demo-one.drv'...
stopping the following units: accounts-daemon.service
NOT restarting the following changed units: greetd.service
reloading the following units: dbus-broker.service
starting the following units: accounts-daemon.service
Done. The new configuration is /nix/store/cccccccccccccccccccccccccccccccc-demo-system
PhoneBox settings synced.
Activated host 'demo'.
"""
    out = io.StringIO()
    Formatter(out, preview=True).run(io.StringIO(update_sample))
    update_text = out.getvalue()
    for expected in (
        "Updating inputs",
        "PhoneBox agent already 0.13.0",
        "MailCraft 0.1.0 → 0.2.0",
        "MailCraft updated",
        "Input updated · nixpkgs",
        "→ 'github:NixOS/nixpkgs/bbbb' (2026-02-01)",
        "Input added · foo",
        "follows 'bar'",
        "You are using different Stylix and NixOS versions.",
        "Stopped units · accounts-daemon.service",
        "Not restarted · greetd.service",
        "Reloaded units · dbus-broker.service",
        "Started units · accounts-daemon.service",
        "Update complete",
    ):
        assert expected in update_text, f"missing {expected!r} in:\n{update_text}"
    assert update_text.count("different Stylix") == 1, update_text
    for unwanted in (
        "• Updated input",
        "Updated /home/demo",
        "unpacking 'github:",
        "evaluation warning:",
        "Rebuild complete",
    ):
        assert unwanted not in update_text, f"unexpected {unwanted!r} in:\n{update_text}"

    out = io.StringIO()
    Formatter(out, preview=True).run(
        io.StringIO(
            "Activating host 'demo' (profile: demo-profile) ...\n"
            "Critical system services changed; installing for the next boot instead ...\n"
            "Reboot to apply the new generation: sudo reboot\n"
        )
    )
    reboot = out.getvalue()
    assert "Reboot required" in reboot and "Critical system services" in reboot, reboot
    print("rebuild-output self-test: ok")


def main():
    if hasattr(signal, "SIGPIPE"):
        signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    if "--self-test" in sys.argv[1:]:
        run_self_test()
        return
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", nargs="?", help="saved raw log to preview")
    parser.add_argument(
        "--color",
        choices=("auto", "always", "never"),
        default="auto",
        help="force or disable ANSI colors (default: auto)",
    )
    args = parser.parse_args()
    out = sys.stdout
    interactive = out.isatty()
    if args.color == "always":
        color = True
    elif args.color == "never":
        color = False
    else:
        color = (
            interactive
            and "NO_COLOR" not in os.environ
            and os.environ.get("TERM") != "dumb"
        )
    formatter = Formatter(
        out,
        color=color,
        interactive=interactive and args.color != "never",
        preview=args.file is not None,
    )
    if args.file:
        with open(args.file, encoding="utf-8", errors="replace") as stream:
            formatter.run(stream)
    else:
        formatter.run(sys.stdin)


if __name__ == "__main__":
    main()
