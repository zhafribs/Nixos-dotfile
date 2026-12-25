# Handoff

Last updated: 2026-12-25
Repo: ~/nixos-btw
Hosts:
- desktop: intel-nvidia -> hostname `nixos-home` (i5-12400F + RTX 4060),
  recreated on the new disk
- laptop: intel-nvidia-laptop -> hostname `nixos-work` (i7-7700HQ + GTX 1050)

This file is live state for the next session. Durable details stay in `README.md`,
`docs/`, and the code. Read `AGENTS.md` before changing anything; keep this file
short and current (no resolved history; use git history and docs for that).

## Current state

- NixOS 26.11. Umbriel + Niri + Noctalia 5.8.0 and Greeter 1.7.3 from the
  upstream `noctalia` / `noctalia-greeter` cachix flake inputs. The desktop is
  rebuilt and running 5.8.0; the laptop still needs a rebuild for the latest
  changes. Code lives in `~/nixos-btw`; username `zhafrisbs`.
- Both hosts boot Limine (2 s timeout) with Secure Boot enabled (user). The
  desktop is fully verified and boots the signed fallback
  `\EFI\BOOT\BOOTX64.EFI`; the laptop also reports Secure Boot enabled (user).
  On this AMI/Aptio board keep `Provision Factory Default keys = Disabled`,
  Secure Boot Mode Custom, and delete all keys before enrolling in Setup Mode.
  With Secure Boot signed the other-OS scan is skipped by design; nothing may
  append to `limine.conf` after signing.
- `activate.sh` detects the host and refuses to switch a host whose disk UUIDs do
  not match. Run `rebuild` to apply repo changes; the running system may lag the
  repo. A switch that changes a critical service installs with
  `nixos-rebuild boot` and asks for a reboot.
- System baseline: `dbus-broker` (duplicate service-file error lines are
  expected); `NetworkManager-wait-online` disabled; weekly `nix.optimise`;
  download buffer 256 MiB; panic/lockup diagnostics, persistent journald (30 s
  sync), and `freeze-report` are enabled. CUPS/printer is laptop-only (details in
  `docs/printing.md`); printing passed on 2026-12-21.
- Known harmless/expected warnings: HP ACPI/TPM, NVIDIA Pascal proprietary taint
  (`open = false`; open modules refuse GP107, so keep them off; desktop Ada uses
  open modules), CPU mitigations, CUPS policy/Colord, keyring daemon
  duplicate-start, accounts/systemd-homed, NetworkManager. `systemctl --failed`
  is empty.
- Input/display: laptop touchpad uses `psmouse.synaptics_intertouch=1` (SMBus/RMI4,
  verified 2026-12-22); laptop mDNS uses Avahi (`resolved` MulticastDNS false);
  desktop has no backlight and uses DDC/CI brightness; HDR detection uses
  `NV_HDR_STATIC_METADATA` and `hdr-env` runs at login before Niri/Umbriel.
- Game drive: generic UDisks/udiskie automount in `home/cli.nix`; unmounted
  internal filesystems mount at login/hotplug under
  `/run/media/<user>/<label-or-UUID>` (LUKS, swap, ESP, RAID/LVM, NTFS/HFS are
  skipped). No drive label/UUID/path is hardcoded. Desktop `sda1` is labelled
  `games`.
- Tailscale: desktop `nixos-home-3` 100.117.135.102, laptop `nixos-work`
  100.100.239.6 (key expiry disabled), phone `oppo-reno4-pro` 100.67.239.74.
  MagicDNS: `nixos-home-3.taila806d4.ts.net`. Tailscale SSH is the only remote
  shell (OpenSSH server disabled); short `nixos-home` resolves to `127.0.0.2` on
  the host, so use the FQDN or `100.x`. `tailscale-watchdog.timer` restarts a
  stuck tailscaled. Avoid `tailscale funnel` unless publishing on purpose.
- Secrets are on the Ventoy stick under `Nixos Files/secrets/` (github_token,
  tailscale_authkey, opencode-auth.json, opencode-go-usage, cachix token).
  `~/.config/secrets/` is local; never commit tokens. `GH_TOKEN` comes from
  `~/.config/secrets/github_token`; the fish OpenCode wrapper imports missing
  auth integrations and the Ventoy chat backup. The laptop GitHub token was
  refreshed with `gh auth login` on 2026-12-23; refresh the stick copy when
  convenient. If the stick is lost, revoke GitHub, Tailscale, DeepSeek and
  OpenCode Go keys.
- Ownership notes: Noctalia state is shared in `home/apps/noctalia/`; the
  OpenCode Go API key stays out of tracked state and comes from the local
  `99-opencode-go-usage-secret.toml` fragment. Wallpaper changes are manual via
  `scripts/system/sync-wallpaper.sh` (capture) or `--apply` (restore); rebuilding
  never touches it. PhoneBox UI edits revert on rebuild: run `phonebox-save`
  first. Umbriel `config.d/` is live-symlinked; do not remove the Noctalia
  autostart without switching. `config.d/outputs.local.toml` is gitignored
  per-machine display state; never mark tracked files skip-worktree.
- OpenCode: Home Manager owns `~/.config/opencode/opencode.json` and the skill
  symlinks (`home/opencode.nix`); an old `.jsonc` is moved aside once. Sync vendor
  repos with `scripts/repo/opencode-skills.sh --vendor-only`; check with
  `--check-vendor`. Maintenance agent `.opencode/agents/maintenance.md` and
  commands `/fix`, `/update`, `/pull`, `/push`, `/verify` live in `.opencode/`.
  The agent cannot run `sudo`, `activate.sh`, `nixos-rebuild`, `git-sync.sh`, or
  destructive commands; switching stays manual. It may commit/push only when
  asked after verification.
- Future project (not started): a second-hand server needs a server host
  type/module that skips desktop/gaming/home wiring; `profiles/intel-none` and
  `amd-none` already cover CPUs without a GPU, and Tailscale SSH is available.
- HyperX Cloud III S Wireless - Unofficial app is installed from flake input
  `hyperx-cloud3s` (`zhafribs/HyperX-Cloud-III-S-Wireless-Unofficial`, locked at
  `f001e41`). Enabled only on `hosts/intel-nvidia` where the `03f0:06be`
  dongle is detected (laptop config no longer installs package, udev rule or
  quirk). `70-hyperx-cloud3s.rules` is installed via udev packages (uaccess
  ACL verified on `/dev/hidraw6`), kernel quirk
  `usbcore.quirks=03f0:06be:r,03f0:02cc:r` is active, and Niri + Umbriel start
  `Ungenuity --minimized` hidden after the tray watcher is ready. HID controls,
  PipeWire playback EQ and mic DSP (RNNoise/high-pass/EQ/gain), live mic meter,
  and CLI actions
  (`hyprx-cloud3s --toggle-mic-mute|--toggle-sidetone|--toggle-eq-bypass|--toggle-rnnoise|--quit`)
  work. Tuned Linux preferences are the repo defaults (Flat and Competitive FPS:
  HeSuVi at `~/.local/share/hyperx-cloud3s/hrir/dtshx.wav`, auto-off Never,
  voice prompts on, hardware EQ on, neutral mic EQ; Competitive FPS active;
  missing HRIR falls back to normal stereo/EQ). HeSuVi 7.1 HRTF convolution
  works on Linux with a 14-channel `hrir.wav`; a bundled copy lives in the
  repo/package (`hrir/dtshx.wav`, fallback for the local file at
  `~/.local/share/hyperx-cloud3s/hrir/dtshx.wav`); DTS/Windows Sonic buttons
  stay Windows-only and firmware updates are excluded. Its NixOS integration
  (flake input/lock, desktop-host enable, Niri/Umbriel autostart) is
  committed and pushed (`845dc1b`, handoff `88899c7`). The Cachix workflow
  also builds `.#packages.x86_64-linux.hyperx-cloud3s` (`59f31b9`), and the
  run after that push succeeded.

## Active investigation: hard lockups / suspend (2026-12-23–25)

- Goal: isolate unexplained hard lockups/self-resets. Leading suspect was RAM.
  2-stick stress passed on 2026-12-25: stressapptest (20 GB, 1 h) and stress-ng
  (`--vm 8 --vm-bytes 16G --verify`, 30 min), 0 errors and no MCE/EDAC/OOM.
  Logs: `~/ramtest/2stick-20261225-043812/`. Still pending: one-stick-at-a-time
  isolation, mprime, and suspend/resume cycling.
- Suspend aborts traced to RustDesk: `rtcwake -m mem` loops aborted with
  `Freezing user space processes failed after 20.007 seconds` on `rustdesk` in
  `nvidia_uvm`. With `rustdesk.service` stopped, 20/20 S3 cycles passed; after
  adding sleep-actions hooks (stop before sleep, start after resume), 20/20
  `systemctl suspend` cycles passed and RustDesk restarted cleanly. Use
  `systemctl suspend` for hook tests; direct `rtcwake` bypasses logind hooks.
  Logs: `~/ramtest/suspend-loop-20261225-115735-norustdesk/` and
  `~/ramtest/suspend-hook-20261225-124616/`.
- Last hard reset with RustDesk active: 2026-12-25 12:14:49 (no shutdown, no
  pstore/NVRM/Xid; 13 zero-byte `.drv` files cleaned). RustDesk was disabled in
  config and applied at 15:11 (`d49db34`, system `swwxvwas...`):
  `rustdesk.service` has empty `WantedBy` and is inactive; `rustdesk --tray` is
  commented out in Umbriel/Niri autostart; the sleep hook restarts it only if
  `/run/rustdesk-was-active` was set before sleep. Keep it disabled until the
  24 h RustDesk-off watch completes (started 13:01). GPU stress passed with
  RustDesk off: 30 min vkmark + 10 min 1080p60 NVENC, max 55.41 C, no
  NVRM/DRM/kernel errors (`~/gputest/gpu-20261225-130757/`). Re-enable later by
  restoring `wantedBy = ["multi-user.target"]` in
  `modules/desktop/rustdesk.nix` and the two autostart lines.
- The RAM/RustDesk results explain the suspend failure mode but not the separate
  hard-lockup cause; keep watching idle uptime. `freeze-report` collects the
  previous boot's logs; no new pstore/NVRM/Xid evidence on recent resets.

## Pending checks

- After the next reboot (2026-12-25 rebuild active): confirm UDisks/udiskie mounts
  the labelled `games` partition at `/run/media/zhafrisbs/games` (not `games1`;
  no fstab entry), skips LUKS/NTFS/HFS, and mounts a hotplug drive automatically.
- After the next rebuild on the laptop: verify the latest audit/boot fixes
  (`/boot` fmask/dmask 0077, keyboard layout in Niri/Umbriel/console, ZapFast
  NVIDIA-only, hardened bootloader paths/backups, gitleaks on push), Secure Boot
  enabled, no failed units, `tailscaled-autoconnect` `Restart=on-failure`,
  greetd mkstemp greeter hook, `noctalia.service` active with `Restart=always`,
  config validation, wallpaper `/etc/wallpapers/current.jpg`, Noctalia plugin
  watchers under `~/.local/share/noctalia/nix-plugins`, Nix Monitor update
  command, and `tailscale-watchdog.timer` active/clean.
- After the next rebuild + `umbriel msg config-reload` (or re-login): verify
  keybind cheatsheets in Niri (`kenn/keybind-cheatsheet`) and Umbriel
  (`soul/umbriel-keybinds`), Luciole at the 0.5 extent and floating 50% × 70%
  picker, Umbriel Settings Cursors dropdown (Off/Glow/Trail/Trail path) with
  live trail, and that the Niri panel stays responsive on the laptop.
- Still unverified: signed Secure Boot `--fresh` wizard end-to-end on the live
  ISO; desktop hibernation test (check swap >= RAM); laptop cold offline boot
  date (two earlier boots showed 5 November / 2017 entries, RTC later correct;
  inspect CMOS if it repeats); Firefox policies in `about:policies`, Sync still
  signed in, Pywalfox colours; wallpaper capture/apply on laptop; PhoneBox page 4
  Discord controls/credentials; `Alt+F4` mic switch with Discord and TeamSpeak;
  generated Stylix palette appearance (dark green; fallback
  `base16Scheme = ./catppuccin-mocha.yaml` in `modules/theming.nix`).
- Known minor: Noctalia state has both HDMI-A-1 and eDP-1 (harmless); laptop has
  no TeamSpeak; Spotify account integration abandoned (403 — app owner needs
  Premium; MPRIS still works); laptop has no printer setup.

## Cautions

- Never commit secrets. PhoneBox local files include Discord/client secrets;
  `config.json.spotify.json`, `discord-token.json`, and `lan-cert.pfx` are local.
- Do not disable Firefox Sync, the password manager, or autofill.
- `Alt+F4` is the mic switch, not close-window; `Mod+Shift+R` is Niri resize, not
  reload (use `niri msg action load-config-file`).
- GPU power limit <= 115 W. No CachyOS/lantian, no NUR, no VS Code; OpenCode is
  primary.
- Hostnames stay `nixos-home`/`nixos-work`; hardware UUIDs are per host.
  `fresh-install.sh` regenerates the host's `default.nix`; re-apply hand-added
  per-host settings after reinstall.
- Wallpaper: capture with `scripts/system/sync-wallpaper.sh`, rebuild for the
  Stylix palette, push; laptop `pull` then `--apply`.
- Tailscale SSH is the only remote shell; HTTPS certificates alone do not serve
  a page (`tailscale serve` does).
- `graphify --code-only` has no Nix AST; use `rg`/`read` for module wiring.

## Workflows

```fish
rebuild   # switch, PhoneBox sync
update    # bump PhoneBox/MailCraft, flake update, switch
pull      # git pull + switch
push      # commit all changes + push (git-sync.sh)
clean     # nh clean all --keep-since 7d --keep 3
```

`update`/`pull` re-run `direnv export fish` after a flake change. `rebuild`,
`update`, `pull`, and `push` log to `~/.cache/nixos-btw/last.log` and keep the
failure in `last-failure.log`; fish `fix` attaches that log to the maintenance
agent. Preview a saved log with
`python3 scripts/repo/rebuild-output.py --color=always ~/.cache/nixos-btw/last.log`.

Manual helpers:

```bash
bash ~/nixos-btw/scripts/system/phonebox-sync
bash ~/nixos-btw/scripts/system/flatpak-sync
bash ~/nixos-btw/scripts/system/sync-wallpaper.sh           # capture
bash ~/nixos-btw/scripts/system/sync-wallpaper.sh --apply   # restore repo image
bash ~/nixos-btw/activate.sh [host]
```

Verify before claiming done:

```bash
bash tests/run.sh
nix fmt
nix eval .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
nix build --no-link .#nixosConfigurations.intel-nvidia.config.system.build.toplevel
nix build --no-link .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel
nix flake check --no-build
nix develop --command statix check .
nix develop --command deadnix --fail home modules
bash -n activate.sh scripts/*.sh
```

## Start-of-session checklist

1. `cd ~/nixos-btw && git status && git log --oneline -5`
2. `bash scripts/repo/opencode-skills.sh --check-vendor`
3. Read this file and `AGENTS.md`; use `README.md`/`docs/` for background.
4. Use Ponytail; verify before claiming success; update only live state here.
