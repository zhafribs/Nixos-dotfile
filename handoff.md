# Handoff

Last updated: 2026-12-25
Repo: ~/nixos-btw
HEAD at writing: d49db34
Hosts:
- desktop: intel-nvidia -> hostname nixos-home (i5-12400F + RTX 4060), recreated
  on the new disk
- laptop: intel-nvidia-laptop -> hostname nixos-work (i7-7700HQ + GTX 1050)

This is the fast path for a fresh session. Read `README.md`,
`docs/ARCHITECTURE.md` and `AGENTS.md` too; this file is the live state.

## Snapshot

- NixOS 26.11, Umbriel + Niri + Noctalia 5.8.0 and Greeter 1.7.3 from the
  upstream `noctalia` / `noctalia-greeter` `cachix` flake inputs (desktop
  rebuilt and running 5.8.0; laptop pending rebuild).
- First install can bootstrap from the public repo with
  `bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)`;
  `install.sh` clones to `~/nixos-btw` and uses
  `nix-shell -p git` when Git is missing; an existing clone is refreshed with
  `git pull --ff-only` before the local script runs, so re-running the
  one-liner after a crash picks up pushed installer fixes; append `--fresh` on the live ISO for
  the interactive whole-disk wizard in `scripts/repo/fresh-install.sh`
  (disk, ext4/btrfs/xfs/f2fs, EFI, swap sized to RAM for hibernation,
  username/hostname, signed Secure Boot when the firmware is in Setup Mode,
  automatic partition/format/mount, ERASE confirmation; `--fresh --dry-run`
  previews). After `nixos-install` the wizard verifies the ESP: Limine
  present, the fallback `\EFI\BOOT\BOOTX64.EFI` installed (this desktop's
  firmware boots the fallback, not the `Limine` NVRAM entry), and a `Limine`
  entry pointing at the new ESP; on failure it prints live-ISO rescue steps
  instead of "reboot now". It also appends the two Cachix substituters to the
  live `/etc/nix/nix.conf` so the install downloads instead of compiling
  umbriel/noctalia/... (ISOs that symlink nix.conf into the read-only store
  get the caches via `NIX_CONFIG` instead) and refuses to install while
  Secure Boot is enforcing. `new-host.sh` prints its "Apply it with
  activate.sh" hint only outside the fresh flow (`NIXOS_ROOT` unset); the
  live ISO must not run activate.sh, it rebuilds the ISO itself.
- Username and repo path: `zhafrisbs`, `~/nixos-btw`.
- CI: GitHub `zhafribs/Nixos-dotfile`, `check.yml` (eval, formatting/statix
  lint, shell syntax, `tests/run.sh`, and `checks`: noctalia-config,
  niri-config, umbriel-config, noctalia-plugins). The update workflow builds
  the Stylix palette first, fixing the two scheduled failures caused by a
  missing `palette.json.drv`.
- Cachix: public `zhafribs` cache (2 GiB) stores locally compiled package
  outputs; `modules/system/nix.nix` trusts it. Each package repo
  (`umbriel-settings`, `niri-settings`, `lifting-plan-calculator`,
  `Proton-Drive-Linux-Cli`) has a `.github/workflows/cachix.yml` that builds
  and pushes its package on main pushes using the `CACHIX_AUTH_TOKEN` secret;
  root `.github/workflows/cachix.yml` is the backup builder. Those four flake
  inputs keep their own nixpkgs (no `follows`) so the cached outputs match.
  Local push token lives at `~/.config/secrets/cachix_token` (not in git;
  copy to Ventoy when mounted).
- Tailscale: current desktop node `nixos-home-3` 100.117.135.102; phone
  `oppo-reno4-pro` 100.67.239.74; MagicDNS
  `nixos-home-3.taila806d4.ts.net`. The old `nixos-home`, `nixos-home-1` and
  `nixos-home-2` records were removed in the Tailscale admin console on
  2026-12-21.
- Laptop touchpad: `psmouse.synaptics_intertouch=1` switches the Synaptics
  touchpad from PS/2 to SMBus/RMI4 (`Synaptics TM3385-001`), fixing libinput
  `Touch jump detected` warnings and Umbriel `tp_tap_handle_state` crashes.
  Applied and verified after reboot on 2026-12-22.
- The running system may lag the repo; run `rebuild` to apply.
- If a switch changes a critical service (e.g. the D-Bus implementation),
  `activate.sh`/`install.sh` installs the generation with `nixos-rebuild boot`
  and asks for a reboot instead of failing the pre-switch check.
- Lifting Plan Calculator comes from the `lpc` flake input
  (`github:zhafribs/lifting-plan-calculator`), installed in
  `modules/desktop/apps.nix`.
- Project policy: Ponytail, verify before claiming done, no secrets in git.
- Saved audit format: `.opencode/skills/kimi-audit` preserves Kimi 3.1 Pro's
  report structure; `AGENTS.md` routes read-only repo/system audits to it so
  DeepSeek Flash 1214 and other models use the same format.
- 2026-12-21 audit hardening (activated and verified on the laptop): Steam migration refuses
  real data directories; stale-config cleanup uses a managed allowlist; host
  names are validated; Noctalia/PhoneBox credential writes are atomic. The fresh
  wizard locks concurrent installs, revalidates disk identity before erasing,
  parses decimal input correctly, checks cleanup/ownership, and verifies signed
  Limine/fallback files. Rebuilds check Secure Boot enrollment/signatures,
  preserve other disks' firmware entries, and keep old OS entries on scan
  failure. Tailscale uses file-based auth keys and skips cleanly when absent;
  GVFS carries the GNOME#878 crash fix. Run `bash tests/run.sh` for the new
  regressions. Audit verification booted `xx9kb25mgxs62jqpaji4mn8r5x11q36s`
  with matching current/booted closures, Secure Boot enabled (user), and no
  failed system/user units. Patched GVFS produced no new core dump; its early
  proxy error recovers and the FUSE mount stays up. The later 2026-12-21
  `update` switched the running closure to
  `sg5jhxwfars6mr07cb62g8nps4xlzd0c`; the booted closure remains
  `xx9kb25mgxs62jqpaji4mn8r5x11q36s` until a normal reboot.
- 2026-12-21 follow-up audit fixes are activated and verified on the desktop:
  greeter-config writes via mkstemp (no symlink-following temp path);
  Tailscale autoconnect retries failed auth and sets Restart=on-failure;
  noctalia-reset stops/starts noctalia.service; discord-compress only
  replaces the output after a successful size check and cleans temp files;
  clean-bootloaders parses inactive efibootmgr entries; install.sh refreshes
  clones via nix-shell when git is missing. Rebuilt and booted
  `30yjxda7adrxk3lh8caa1118856nr29x` (current=booted), Secure Boot enabled
  (user), no failed system/user units; greetd active,
  tailscaled-autoconnect shows Restart=on-failure, and noctalia-reset
  restarted noctalia.service under Umbriel without niri (old state backed up
  beside settings.toml). Verified: `bash tests/run.sh`, `nix fmt`,
  `nix flake check --no-build`, statix, deadnix, shell syntax, both host
  toplevel drvPath evaluations and the intel-nvidia toplevel build.
- 2026-12-23 installer guide fixes: `install.sh` continues to `activate.sh`
  when the pre-rebuild OpenCode skill sync fails and lets the post-switch sync
  retry; `opencode-skills.sh --vendor-only` and `--check-vendor` parse the
  manifest with Nix when Node is absent (stock NixOS before the rebuild); the
  fresh wizard accepts its default `nixos` username again. Covered by
  `tests/run.sh`; both guide notes in `README.md` and `docs/install.md` now
  call out the Secure Boot requirement.

## Current setup

### System / boot warnings

- D-Bus uses the default **`dbus-broker`**. It logs duplicate service files at
  error level; those lines are expected and harmless. The classic
  `dbus-daemon` experiment was reverted because it forced a reboot when
  switching an existing broker install.
- CUPS: `cupsd` runs against `/var/lib/cups`; `cupsd.conf` and
  `cups-files.conf` are regular copies refreshed in preStart. This avoids the
  `Unable to change ownership ... Bad file descriptor` errors from CUPS 2.4.20
  on NixOS symlinked configs. Printing is laptop-only
  (`hosts/intel-nvidia-laptop/printing.nix`, imported only by that host; the
  desktop has no CUPS/Samba printer setup). The Brother queue
  (`Brother_MFC_J3540DW_HQ`) uses the vendor PPD over
  `ipp://192.168.1.206/ipp/print`; mDNS discovery of the printer fails on
  this LAN and its IPP endpoint rejects TLS (`ipps`), so it uses plain IPP on
  the fixed LAN address. Only its PDF `*cupsFilter` remains, so CUPS converts
  PostScript and other input to PDF first. The queue is
  `BRResolution=Normal` (300 dpi) with `BRMonoColor=FullColor`. The vendor
  filter is hard-capped at A4 300 dpi (a 600 dpi raster crashes it, and
  `Fine` is slow), so the 600 dpi driverless test is in `docs/printing.md`.
  The Scan to Network profile uses the laptop hostname, so keep `nmbd` despite
  its 4.4 s readiness delay. Print job 49 and an SMB scan both passed on
  2026-12-21; the scan arrived in `~/Scan`.
- Login keyring: greetd includes `login`'s PAM stack, so the keyring unlocks
  at login. The line `gkr-pam: unable to locate daemon control file` is
  harmless; the next lines show the stashed password and successful unlock.
  If the keyring prompts every boot, the keyring password differs from the
  login password; fix it in Seahorse or recreate `login.keyring`.
- Laptop mDNS: `hosts/intel-nvidia-laptop` sets
  `services.resolved.settings.Resolve.MulticastDNS = false`; Avahi is the
  mDNS responder. The desktop keeps both stacks.
- Boot is **Limine only**. `boot.loader.timeout = 2` (was 5). The pinned
  nixpkgs still ships the Python Limine installer; `enableNg` (Rust) lands
  after our pin (nixpkgs#493017), switch when the flake bump brings it.
  `my.boot.secureBoot` (default true) signs Limine with sbctl keys and
  enrolls them while the firmware is in Setup Mode; both hosts enable it.
  The desktop is verified end-to-end: SetupMode 0 / SecureBoot 1, `bootctl
  status` reports `Secure Boot: enabled (user)`, PK is our generated key
  (Owner GUID b67623db-2852-4955-a0e0-bdbe88ff4456), and it boots the signed
  fallback `\EFI\BOOT\BOOTX64.EFI` via `UEFI OS`. The laptop also reports
  `Secure Boot: enabled (user)` with SetupMode 0. Firmware gotcha on this
  AMI/Aptio board: **Provision Factory Default keys [Enabled]** re-provisions
  the factory PK, so Setup Mode never sticks; set it Disabled, Delete all
  Secure Boot variables, Save & Exit. Keep Secure Boot Mode Custom and
  Provision Disabled after enrolling. The other-OS entry scan is then
  skipped by design (the config checksum is enrolled into the signed binary,
  so nothing may append to limine.conf after signing).
  `scripts/system/clean-bootloaders.sh` runs from
  `boot.loader.limine.extraInstallCommands` with `--apply --remove-systemd-boot
  --quiet`: it backs up and replaces the fallback `\EFI\BOOT\BOOTX64.EFI` with
  Limine, removes GRUB files/entries, removes systemd-boot
  (`/boot/EFI/systemd`, `/boot/loader`) and its `Linux Boot Manager` entry, and
  puts the `Limine` entry that points at `/boot`'s own partition first in
  `BootOrder`. Entries on other disks (CachyOS keeps its own Limine on a second
  ESP) stay behind it, so the firmware cannot hand the boot to them. It does
  nothing unless Limine is already installed; cleanup or Secure Boot
  verification failures now abort the rebuild. The old per-host
  `cleanStaleSystemdBootEntries` activation script was removed. `efibootmgr` is in `modules/system/packages.nix` for inspection.
- Boot/system speed: `NetworkManager-wait-online` is disabled (6.1 s
  measured per boot, gates nothing); store optimisation is a weekly
  `nix.optimise` pass instead of `auto-optimise-store` on every rebuild;
  `nix.settings.download-buffer-size` is 256 MiB.
- Freeze diagnostics: `modules/system/kernel.nix` enables panic/lockup
  backtraces and 15 s panic reboot; `journald` keeps persistent logs with 30 s
  sync; `freeze-report` (`scripts/system/freeze-report.sh`, wrapped in
  `home/cli.nix`) collects the previous boot's logs.
- 2026-12-23 freezes at 05:11 and 08:19 happened with screen-off/DPMS actions
  removed and with Ethernet/WAN reachable immediately before the 08:19 freeze
  (an 8-minute-old boot while idle). No new pstore, NVRM/Xid, or kernel error.
  Network/ISP and DPMS are ruled out.
- 2026-12-23 evening: after manual BIOS RAM frequency/timing tweaks, a
  lock-and-suspend test entered S3, pressing power caused an unclean reboot,
  and the next boot (18:07) froze about a minute after login (18:08:25) with
  no pstore/NVRM/Xid either. User reset all BIOS RAM settings to Auto and
  booted at 18:10.
- 2026-12-24 02:30: user reports every manual RAM setting tried so far
  crashes on wake from suspend. Testing BIOS RAM config: everything Auto
  except DRAM Timing Mode = Link, Memory Fast Boot = No Training, and Memory
  Fast Boot When OC Fail = Enabled (Disabled not tested). The earlier
  MemTest86+ 4-pass result was on a baseline config and does not cover these
  timing/training changes. RAM/BIOS memory instability is the leading suspect.
  GitHub reports corrected and closed: noctalia-dev/umbriel#1333 (retitled,
  closed as not planned), NVIDIA/open-gpu-kernel-modules#1691 (closed as not
  planned), and local #1 (closed as completed, mitigated by Noctalia's
  Restart=always service). Monitor suspend/resume and idle uptime before
  calling the RAM config stable.
- 2026-12-25 04:38-06:08: 2-stick RAM stress passed: stressapptest
  (20 GB, 1 h) reported 0 errors / 0 hardware incidents, and stress-ng
  (`--vm 8 --vm-bytes 16G --verify`, 30 min) reported 0 failures. No
  MCE/EDAC/OOM in the kernel journal. Logs are in
  `~/ramtest/2stick-20261225-043812/`. Still pending: suspend/resume
  cycling, mprime, and one-stick-at-a-time isolation.
- 2026-12-25 11:43-11:53 suspend/resume loops (`rtcwake -m mem -s 15`):
  run1 had 5 clean S3 cycles and run2 had 4; the next cycle in both aborted
  suspend with `Freezing user space processes failed after 20.007 seconds`
  on a dying `rustdesk` stuck in `nvidia_uvm` (`uvm_va_space_mm_shutdown`).
  `rustdesk.service` respawns sudo'ed `rustdesk --server` on every DRM
  pause/resume. Run1 cycle 6 was also this abort, not a successful resume.
  Logs: `~/ramtest/suspend-loop-20261225-114141/` and
  `~/ramtest/suspend-loop-20261225-114630-run2/`. This is a stronger lead for
  suspend failures than RAM.
- 2026-12-25 11:58-12:05: repeated the 20-cycle loop with
  `rustdesk.service` stopped: 20/20 S3 cycles completed, 20 S3 wakeups, and
  RustDesk restarted afterward. No freeze failures or NVRM errors, only
  nvidia-drm flip-event timeout warnings on some resumes. Logs:
  `~/ramtest/suspend-loop-20261225-115735-norustdesk/`. Confirms RustDesk's
  respawned `--server` was blocking suspend via `nvidia_uvm`; RAM is cleared
  for this failure mode. Next: stop/start RustDesk automatically around sleep
  and retest; the separate hard-lockup cause remains open.
- 2026-12-25 12:14: previous boot ended abruptly at 12:14:49 (last entry
  nix-daemon accepted a connection; no shutdown or kernel error) after
  RustDesk had been restarted at 12:05:53; next boot at 12:16:03. 13
  zero-byte `.drv` files created around 12:14:39 were removed from the
  store. User confirms the machine hard-rebooted itself, not a manual
  reboot; no new `/var/lib/systemd/pstore` entry. This is another
  unexplained hard lockup/self-reset with RustDesk active; test a long
  run with `rustdesk.service` stopped next.
- 2026-12-25 12:42: RustDesk sleep hook rebuilt and activated (`969c73e`;
  current system `yyim6val...`): sleep-actions stops `rustdesk.service`
  before sleep and starts it after resume. Direct `rtcwake -m mem` bypasses
  the logind hooks, so hook tests use `systemctl suspend` instead.
- 2026-12-25 12:46-12:55: 20/20 `systemctl suspend` cycles with RustDesk
  active before each cycle passed: every cycle woke from S3, sleep-actions
  stopped and restarted RustDesk (new MainPID after each resume), and the
  kernel log had no freeze/NVRM/DRM errors. Logs:
  `~/ramtest/suspend-hook-20261225-124616/`. First timing attempt at
  `...-124347` got one clean cycle then hit "suspend already in progress"
  because logind returns before the delayed suspend. Hook verified; hard
  lockups remain open.
- 2026-12-25 13:01: RustDesk-off hard-lockup test started:
  `rustdesk.service` stopped (inactive, no rustdesk processes).
  `systemctl disable` failed because `/etc/systemd/system` is read-only;
  the unit remains enabled and will start on reboot, and the sleep hook's
  resume command starts it on resume. Re-stop after any reboot/resume; target
  24 h without RustDesk.
- 2026-12-25 13:07-13:48: GPU stress passed with RustDesk inactive:
  30 min vkmark Vulkan on RTX 4060 (driver 620.73.04, 1280x720 immediate)
  + 10 min ffmpeg 1080p60 h264_nvenc. nvidia-smi every 2 s: max temp
  55.41 C, GPU util up to 94%, P0 clocks 2760/8501 MHz, throttle 0x400
  under load; vkmark score 22603. No NVRM/Xid/DRM/kernel errors. Logs:
  `~/gputest/gpu-20261225-130757/`. RustDesk remained inactive; 24 h
  hard-lockup watch continues.
- 2026-12-25 15:11: RustDesk disabled in config and applied (`d49db34`;
  system `swwxvwas...`): `rustdesk.service` has empty `WantedBy` (no
  multi-user.target.wants symlink) and is inactive; `rustdesk --tray` is
  commented out in Umbriel and Niri autostart; the sleep hook only restarts
  it if `/run/rustdesk-was-active` was set before sleep. Re-enable later by
  restoring `wantedBy = ["multi-user.target"]` in
  `modules/desktop/rustdesk.nix` and the two autostart lines. The 24 h
  RustDesk-off watch continues from 13:01.
- Noctalia Greeter refresh: `greeter.toml` is no longer the stock build-time
  tmpfiles `L+` symlink. `systemd.services.greetd.preStart` runs
  `scripts/system/greeter-config.py`, writing
  `/var/lib/noctalia-greeter/greeter.toml` from the Nix base settings
  (`greeter-base.toml`) plus the per-output refresh rates in
  `outputs.local.toml` (via `~/.config/umbriel/umbriel-outputs.toml`). No
  per-host pin: the login screen follows the session's picked modes and keeps
  the EDID preferred mode when none is pinned. An explicit
  `services.displayManager.noctalia-greeter.settings.output.refresh_rate` still
  wins.
- Remaining warnings are firmware/hardware or defaults: HP ACPI/TPM (BIOS
  F.24), NVIDIA proprietary taint on Pascal (`open = false`; the open modules
  were tested and refuse GP107 with `does not include the required GPU`, so
  keep them off; desktop Ada uses open modules), CPU mitigations, CUPS
  policy/Colord, keyring daemon
  duplicate-start, accounts/systemd-homed, NetworkManager. `systemctl --failed`
  is empty.

### Game library drive

- Auto-mount is generic through UDisks/`udiskie` (`home/cli.nix` plus the
  polkit rule in `modules/system/services.nix`): unmounted internal filesystems
  mount at login and hotplug under `/run/media/<user>/<label or UUID>`. LUKS,
  swap, ESP/recovery/RAID/LVM (UDisks-ignored), and NTFS/HFS filesystems are
  skipped by default; `modules/gaming/steam.nix` only configures
  Steam/Gamescope. No label, UUID, or host path is hardcoded, so any user's
  extra drive works. The desktop's `sda1` is labelled `games`, so UDisks still
  mounts it at `/run/media/zhafrisbs/games` where Steam expects
  `SteamLibrary`. Activated on the desktop 2026-12-25 (`kgkb3v6...`): in the
  current boot the stale root-owned `/run/media/zhafrisbs/games` directory
  from the old tmpfiles rule made UDisks choose `/run/media/zhafrisbs/games1`;
  a reboot clears `/run` so it should use `games`.

### PhoneBox

- Agent 0.13.0 pinned in `pkgs/phonebox-agent`; `update` runs
  `scripts/repo/update-phonebox.sh`.
- Service `phonebox.service` from `home/phonebox.nix`; its PATH includes the
  Home Manager profile (fzf/opencode fix) and its `ExecStart` loads `GH_TOKEN`
  from `~/.config/secrets/github_token`, so the GitHub widget's `gh auth
  status` works without `gh auth login`.
- Pages: Home, Sessions, Shortcuts, Discord, Processes, Music, OBS. Page 4
  (Discord) is full width; page 7 (OBS) is the OBS Studio page.
- OBS page: the `obs` widget (6x6) shows live/recording timers, the current
  scene and scene buttons; `obs-mixer` (6x6, vertical) gives per-input volume
  and mute. Controls need `control: true` on the widget; OBS's WebSocket
  server must be enabled in OBS (Tools › WebSocket Server Settings).
- The OBS connection (`obs.enabled`, `obs.url`, `obs.password`) is
  machine-local in `~/.config/PhoneBox/config.json`; it is deliberately not in
  `settings.json`, so `phonebox-sync` does not overwrite it.
- 12 shortcut keys, including `mic-discord` and `mic-teamspeak`; icons under
  `home/apps/phonebox/icons`.
- `home/apps/phonebox/settings.json` (pages/settings) and
  `shortcuts.json`; `scripts/system/phonebox-sync` applies them, and `activate.sh`
  runs it on every switch.
- Pairing, LAN, Discord client ID/secret/token and other machine state stay
  local in `~/.config/PhoneBox/`.
- PhoneBox UI page/setting/shortcut edits are reverted on `rebuild`. Run
  `phonebox-save` before rebuilding (or `scripts/desktop/phonebox-save --dry-run`
  first); it copies pages, shortcuts, shared settings and icons into
  `home/apps/phonebox` and drops per-machine audio device IDs.
- Mic switch: `mic-toggle` mutes Discord/TeamSpeak at the PipeWire stream
  level; `Alt+F4` swaps. Two keys share one pushed state. Keep both apps
  unmuted in-app. `Alt+F4` is grabbed with `allow-inhibiting=false`, so games
  and apps do not receive it.
- TeamSpeak is a manual Wine install on the desktop only; the laptop has
  Discord only.
- Spotify account integration was abandoned: Spotify returns 403 because the
  app owner needs Premium. Media control through MPRIS/playerctl still works;
  Spotify is installed.
- Discord is connected as `Pokye` on the desktop; credentials/token are
  per-machine.

### Tailscale / remote access

- `services.tailscale` is enabled with `openFirewall`; the OpenSSH server is
  disabled (`ssh` client stays installed). Remote shell is Tailscale SSH only.
- PhoneBox works over Tailscale from another ISP. The agent listens on port
  8766 but the firewall allows 8766 only on `tailscale0`; the `phones` array
  in its config can be empty even when the phone app works, so do not use that
  array as the connection indicator.
- Tailscale SSH is enabled (`RunSSH: true`). There is no local SSH key pair
  and no `authorized_keys`; the Tailscale path needs none. Re-enable
  `services.openssh` in a host if ordinary SSH is ever needed.
- LocalSend keeps LAN ports TCP/UDP 53317 open. `systemd-resolved` uses
  Cloudflare (`1.1.1.1`, `1.0.0.1`) as default DNS and Google (`8.8.8.8`,
  `8.8.4.4`) as backup via global `Domains=~.`, with opportunistic
  `DNSOverTLS` (server hostnames `one.one.one.one`/`dns.google`); Tailscale
  MagicDNS keeps its more specific domains and plain resolver. LLMNR is
  disabled; Avahi stays for the printer and LocalSend discovery.
- On the host, the short name `nixos-home` resolves through `/etc/hosts` to
  `127.0.0.2`. Use `nixos-home-3.taila806d4.ts.net` or `100.117.135.102` for SSH.
- HTTPS certificates are enabled in the tailnet, but `tailscale serve` has no
  config. The `*.ts.net` name has no web server until
  `tailscale serve --bg 8765`; the PhoneBox app does not use it. Avoid
  `tailscale funnel` unless you intend to publish a service.
- The laptop `nixos-work` is not on the tailnet yet; the service is already
  enabled by `network.nix`. Run `sudo tailscale up --ssh` there and finish the
  browser login. For non-interactive login, put the key in
  `Nixos Files/secrets/tailscale_authkey` on the Ventoy stick; `activate.sh`
  restores it and `network.nix` uses it as `authKeyFile`.
- `tailscale-watchdog` (`scripts/system/tailscale-watchdog.sh`) runs every
  minute: if `tailscaled` is `Running` with the "Unable to connect to the
  Tailscale coordination server" health warning and HTTPS to
  `controlplane.tailscale.com` succeeds, it restarts `tailscaled`. Added
  2026-12-24 after tailscaled 1.106.3 reused a dead control TCP socket for
  ~15 min after a network blip; a restart cleared it. Restart briefly drops
  active Tailscale SSH sessions.

### Secrets (Ventoy stick)

- This repo is public: never commit a token. Portable tokens live on the
  Ventoy stick at `Nixos Files/secrets/`: `github_token`,
  `tailscale_authkey`, `opencode-auth.json` and `opencode-go-usage`.
- On 2026-12-23 the laptop re-authenticated GitHub with `gh auth login`
  device flow (scopes `gist, read:org, repo`) after the fine-grained PAT was
  revoked and the Ventoy stick was unavailable. The new laptop token is in
  `~/.config/secrets/github_token` and `~/.config/gh/hosts.yml`; the Ventoy
  copy still holds the desktop `gh` token, which remains valid, so no token
  transfer is needed. Refresh the stick backup when convenient.
- `activate.sh` copies missing files to `~/.config/secrets/` (mode 600) and
  refreshes `opencode-auth.json` when the stick copy changes;
  `install.sh --fresh` copies them into the new home before the first boot.
  Other existing tokens are never overwritten.
- `github_token` feeds `GH_TOKEN` in fish and the git credential helper, so
  `git push` works without `gh auth login`. `tailscale_authkey` feeds
  `services.tailscale.authKeyFile`. When `opencode-auth.json` changes, the
  fish OpenCode wrapper imports only integrations missing from OpenCode's
  credential store (DeepSeek, OpenCode Go, etc.), like the chat import.
  `opencode-go-usage` is rendered by Home Manager activation into
  `~/.config/noctalia/99-opencode-go-usage-secret.toml`; keep the plugin's
  `api_key` out of tracked `home/apps/noctalia/state/settings.toml` and
  `home/apps/noctalia/config.toml` (`99-` sorts before `config.toml`
  alphabetically, so the fragment must remain the only source), and do not
  edit it in Noctalia Settings, which would write it back into tracked state.
- If the stick is lost, revoke the GitHub token, the Tailscale key, the DeepSeek
  API key and the OpenCode Go API key.

### Wallpaper and theming

- Wallpaper: `home/apps/noctalia/wallpapers/current.jpg`, exposed at
  `/etc/wallpapers/current.jpg`.
- `scripts/system/sync-wallpaper.sh` copies the current Noctalia wallpaper into the
  repo (default, also works on double-click); `--apply` points Noctalia back at
  `/etc/wallpapers/current.jpg` and reapplies templates.
- Rebuilding never touches the wallpaper: `rebuild`, `update`, `pull` and
  `activate.sh` leave it alone. Run the script yourself when you change it,
  then `push` to sync the image to the other machine.
- Stylix generates its palette from the repo wallpaper. `base16Scheme` was
  removed; `modules/catppuccin-mocha.yaml` remains as a fallback.
- CI builds `config.stylix.generated.json` before
  `nix flake check --no-build`, because the generated palette is an
  import-from-derivation.
- Noctalia GUI colours (kitty/btop/GTK/Qt) use Noctalia's wallpaper palette
  (`m3-tonal-spot`). Stylix uses its own image generator for the CLI. Both
  follow the wallpaper, but they are not byte-identical.
- Stylix active on: starship and fonts. The font targets are effectively
  no-ops: `modules/theming.nix` hardcodes the same packages and
  `fonts.fontconfig.defaultFonts` values that Stylix would add.
- Stylix disabled on: Noctalia, GNOME, kitty, btop, GTK, Qt, KDE, opencode,
  fish, bat, fzf, GNOME Text Editor, GtkSourceView, Limine, Plymouth and the
  TTY console. Home Manager asserts `stylix.targets.noctalia` stays disabled.
- OnlyOffice is not a Stylix target and its custom-theme startup handling is
  unreliable, so it uses the built-in **Modern Dark** theme. `home/files.nix`
  pins it with `[General] UITheme=theme-night` in `DesktopEditors.conf` (same
  activation as the system title bar). No local theme file or app patch.
  Noctalia owns the GUI configs; the rest use their own defaults.
- Limine (`modules/system/boot.nix`) uses a Catppuccin Mocha theme: the NixOS
  Catppuccin wallpaper plus a matching palette, blue "NixOS" title, and
  green/yellow help text. Stylix does not generate it.
- Plymouth uses the `details` theme: it shows systemd's boot messages as text.
  `console.colors` sets the 16-colour VT palette to Catppuccin Mocha (base
  background, text foreground, Mocha accents), so the splash and TTYs are
  Catppuccin. `quiet` is intentionally absent so the messages are visible.
  Stylix's Plymouth and console themes stay disabled.
- Stylix is also disabled on fish (both the NixOS and Home Manager targets),
  so fish keeps its built-in colours. Compare with the Stylix palette before
  deciding whether to keep it.
- Brightness: the desktop has no `/sys/class/backlight`, so Noctalia uses
  DDC/CI. `hardware.i2c.enable = true` loads `i2c-dev` and adds the udev rule;
  the user is in `i2c` and `video`. Noctalia state has
  `[brightness] enable_ddcutil = true`. After a new device node or a group
  change, `sudo udevadm trigger --subsystem-match=i2c-dev` and re-login.
- Cursor defaults to Bibata: `umbriel-settings` owns GTK settings.ini,
  xsettingsd, Umbriel `input.cursor`, `effects.cursor`, and GSettings; Niri and
  `XCURSOR_THEME` keep the Nix defaults. Cursor effects default to `trail`
  (`glow`, `trail-path` bundled; local `effects/trail` shader shifts the tail
  from the hotspot to the cursor center).
- Solid `color:#...` wallpapers cannot be captured as the repo image and are
  skipped.
- Noctalia state (`home/apps/noctalia/state/settings.toml`) is shared; stale
  wallpaper paths, greeter sync, `niri_config`, and duplicate plugin
  `update_command` were removed, so declarative `config.toml` and
  `90-plugins.toml` own them. `scripts/system/noctalia-reset.sh` now prunes
  only conflicting wallpaper/greeter/plugin_settings overrides and keeps local
  bar/widget/lockscreen state. `noctalia-export` prints the effective config
  with credential-like keys stripped, and `noctalia-diff` shows runtime
  overrides vs the declarative config. The OpenCode Go `api_key` is deliberately
  absent from tracked state and comes from the local secret fragment described
  above.
- Generated Qt6ct `colors/noctalia.conf` and `home/config/kdeglobals` are
  gitignored machine-local files seeded once from `noctalia.default.conf` and
  `kdeglobals.default`; Noctalia rewrites them when its palette changes.
- Noctalia plugins come from the pinned flake inputs
  (`noctalia-official-plugins`, `noctalia-community-plugins`); local patches
  build with `patch --fuzz=0`. Activation mirrors the enabled plugin set to
  `~/.local/share/noctalia/nix-plugins` and `90-plugins.toml` points the local
  source there, so Noctalia's inotify watchers stay off `/nix/store` during
  `nix store optimise`. CI lints all mirrored plugins.
- Noctalia hardening: `launch_apps_as_systemd_services = true`,
  `setup_wizard_enabled = false`, `lockscreen.dnd = true`, notification history
  retention 48 h; the HM service forces `Restart=always`, `RestartSec=5`,
  `StartLimitBurst=5` per 60 s. Activation runs `config-reload` and
  `templates-apply` when the shell is active.

### Power management

- Noctalia idle: lock after 5 minutes; no automatic suspend.
  `pre_action_fade_seconds = 2`; the idle behavior lives in
  `home/apps/noctalia/config.toml`.
- Keys: `Mod+Shift+S` lock and suspend, `Mod+Shift+H` hibernate.
- logind: lid close suspends, docked lid is ignored, a short power-button
  press suspends and a long press powers off, the hibernate key hibernates.
- `boot.resumeDevice` is derived from the first swap device in the shared
  `modules/system/power.nix`; hibernate needs swap at least as large as RAM.
- Test hibernate on both hosts after `rebuild`; suspend is already available
  through logind and Noctalia.

### Umbriel session

- Noctalia runs as the `noctalia.service` systemd user service from the
  upstream Home Manager module (`programs.noctalia.systemd.enable = true` in
  `home/noctalia.nix`; `Restart = "always"` forced; the NixOS module keeps
  `recommendedServices` with no system unit). `checkConfig = true` validates
  `home/apps/noctalia/config.toml` at build time and `extraPackages` supplies
  plugin CLI deps (`nix`, `nixos-rebuild-ng`, `git`, `niri`, `umbriel`,
  coreutils/grep/awk/procps). On 2026-12-21 03:10 the Umbriel-autostarted Noctalia
  lost its Wayland connection (`display_error=104`, `failed to read client connection`)
  and exited 0, leaving a gray session until Ctrl+Alt+Delete `session-quit`.
  The laptop service is active with `Restart=always` under Umbriel; Niri still
  needs a re-login check. Caution: `home/apps/umbriel/config.d/` is
  live-symlinked, so removing the `noctalia` autostart takes effect on the next
  login immediately while `noctalia.service` only exists after `rebuild`;
  never remove the autostart without switching.
- Umbriel is the default greeter session and Niri is enabled alongside it on
  both hosts (the Steam Gaming Mode session is still disabled). Umbriel is
  configured in `modules/compositors/umbriel.nix` via
  `programs.umbriel.enable = true` (`my.compositors.umbriel.enable`, default
  true) and routes XDG portals through `xdg.portal.config.umbriel` (Umbriel
  backend + Luciole FileChooser). Niri lives in `modules/compositors/niri.nix`
  behind `my.compositors.niri.enable` (set true in both hosts) and mirrors the
  latest Umbriel keymap/rules where Niri supports them. Niri uses the Noctalia
  `raycursive/niri-displays` plugin (local override in
  `home/noctalia.nix` + `patches/noctalia-niri-displays.patch`); each change is
  saved to the shared `config.d/outputs.local.toml` and rendered to
  `~/.config/niri/outputs.kdl` by `niri-output-save`. `niri-settings`
  (`zhafribs/niri-settings`, flake input `niriSettings`) is the full C++
  Noctalia UI 5.6 Niri settings app in `modules/desktop/apps.nix`; Niri binds
  `Mod+Shift+Z` to it, it validates and writes
  `~/.config/niri/niri-settings.kdl` (optional include in
  `home/niri/default.nix`) and its Displays page updates `outputs.kdl` plus the
  shared `outputs.local.toml` via `niri-output-save`. At commit `8dd2695` it
  matches Umbriel Settings' structure: grouped sidebar, overview dashboard
  (status cards, config locations, outputs, build details), page/section search
  with pinned shortcut pills, colourable schema controls with multiline KDL
  editors and advanced details, a draggable display arrangement canvas with
  snapping and per-output cards (Auto max mode, scale, rotation, position,
  focus-at-startup, variable refresh rate off/on/on-demand, backdrop/background
  colors, per-output hot corners), saved display profiles (manual Apply when
  the same monitor set is connected, plus an Auto-switch watcher), visual
  clickable hot corners, animation motion presets with per-animation
  duration/easing, cubic-bezier point editors and spring damping/stiffness/
  epsilon editors (raw KDL fallback for custom shaders), card-based keybind editing (chord badges, inline edit
  card, staged add/remove, search, GIO file button, shortcut recorder,
  duplicate-chord conflict badges, niri action picker, and bind properties:
  overlay title/`null`, repeat, allow-when-locked, allow-inhibiting, cooldown),
  tabbed Window/Layer/Workspace rule block editors with open-window/layer
  pickers, a rule builder (match app-id/title or namespace, floating/maximized/
  fullscreen, place-within-backdrop, opacity) and inherited-rule copy, an
  Autostart list editor for commands and shell commands, a **Config files**
  page (include tree, editable writable files, read-only Nix-store symlinks,
  validate/backup/reload on save), an **Import & Export** page (JSON bundle of
  managed/binds/outputs/profiles with preview, backup and validation rollback),
  a **Welcome** first-run page, and a **Check** page (also
  `niri-settings-backend --check [--json]`) for `niri validate`, include
  problems, unloaded `.kdl` files, duplicate chords and missing programs with
  fix hints. It also keeps display **Try** with detached 30 s rollback
  (Keep / Go back), persisted drafts, review-before-Apply via Ctrl+S, live
  Displays/Keybinds refresh every 1.5 s, and the **Backups** page (newest 30
  per file, unified diff preview against current file, restore/delete). Ctrl+R
  reloads and Ctrl+F focuses search; trial tokens, drafts, backups,
  `display-profiles.json`, watcher pid/state and `welcome.dismissed` live under
  `$XDG_STATE_HOME/niri-settings/`. `home/niri/default.nix` runs a per-user
  `niri-settings-profiles.service` (`--backend-profile-watch-persistent`) so
  auto-switch survives reboot; `flake.nix` passes `niriSettings` into Home
  Manager and `nix/package.nix` exposes `passthru.backend`. The watcher
  discovers `/run/user/$UID/niri.*.sock` itself when the user service starts
  before Niri exports `NIRI_SOCKET` (fixed in `befe77b`). After the 2026-12-25
  reboot, `/run/booted-system` matched `/run/current-system`, no system or user
  units failed, `niri-settings` and its backend self-test/check passed, and the
  watcher service was enabled and active. At `53141cb`,
  motion presets and Niri defaults reset capture the animation option list by
  value; resetting staged 11 animation removals and Apply removed only the
  managed `animations {}` block. On 2026-12-25 commit `96a09f7` promoted the
  managed overrides to Nix defaults: `home/niri/settings.nix` now owns
  `layout.always-center-single-column` and the six Niri-supported Umbriel
  motion springs (workspace-switch 450, window-open 500, window-close 750,
  window-movement 450, window-resize 500, overview-open-close 450; all
  damping-ratio 1.0, epsilon 0.0001), the installed system switched to
  `/nix/store/02hd2gjg15ffxs4zcf54jpdcwbj8jwmi-…`, and the seven matching
  overrides were cleared from `niri-settings.kdl` (managed set empty);
  `niri validate` passed and no system or user units failed. `/run/booted-system`
  will sync at the next reboot. Umbriel's cursor trail, zoom style/scale,
  windows-drag physics, border/opacity-only springs, separate overview
  workspace curve and global smooth curve are unsupported by Niri and ignored.
  `drm-lease` and `max-bpc` are intentionally
  omitted because Niri 26.04's `niri validate` rejects those next-release
  output keys. Interactive checks ran under live Niri with `wlrctl` plus local
  `wlrptr`/`wlrkbd` helpers (Niri 26.04 keeps the compositor keymap for `wlrctl
  keyboard type`), and a temporary fake-Niri config exercised search, display
  drag/trial, keybind add/recorded chord + conflict badges/action picker/props,
  autostart, window rule/gesture apply, animation reset, profile save/apply/
  delete, VRR/backdrop-color staging and Apply, the Check page, Welcome
  dismissal, Config files, Rules builder/open-window picker and Transfer
  export/preview. A real `niri validate` accepted generated outputs with VRR
  on-demand, backdrop/background colors and per-output hot corners; the
  Auto-switch watcher applied a saved profile when fake outputs changed and
  exited cleanly after the last auto profile was removed. Backend self-tests
  cover advanced outputs, profiles, checks, keybind props, config file save,
  backup diffs, bundle export/preview/import, welcome dismissal and output
  write round-trips; `statix check .` now exits 0 after fixing the two
  `manual_inherit` warnings.
- Umbriel and its portal (`umbriel` + `xdg-desktop-portal-umbriel`) come from
  the `umbriel` flake input (`github:noctalia-dev/umbriel/cachix`, the
  CI-tested branch), not from nixpkgs 26.11. It keeps its upstream nixpkgs (no
  `inputs.nixpkgs.follows`) so both package paths match the Noctalia binary
  cache and do not compile locally. `modules/compositors/umbriel.nix` only
  sets `programs.umbriel.package` and `portalPackage` from the input.
- Config: `home/apps/umbriel/config.toml` plus its included tables in
  `home/apps/umbriel/config.d/`, both symlinked under
  `~/.config/umbriel/` by `home/files.nix`. It starts Noctalia and the tray
  apps, and ports the Niri keymap and window rules.
- Upstream issue #1358 proposes a fix for `sloppy` hover focus gaps (keybind
  focus staying inside the same window, missing invalidation on vertical
  moves/swaps/column-first-last, and invalidation consumed during layout
  animation). The local patch was dropped after proposing it upstream in commit
  `49953ad`; Umbriel uses the upstream binary cache again until upstream ships
  an equivalent fix.
- `umbriel-settings` (zhafribs fork of theblack-don/umbriel-settings) is
  installed from the flake input at commit `a92c1a9`. Its Keybinds editor is
  intentionally removed: keybinds stay Nix-owned in
  `config.d/keybinds.toml`; all other pages remain. It adds display **Try**
  with a detached 30 s automatic rollback, persistent unsaved drafts and a
  review screen before Apply, live picks/refresh through `umbriel outputs`,
  `umbriel windows`, `umbriel focused-window` and `umbriel layers`, a
  **Rules & Devices** page for managed layer rules, scratchpads, input devices,
  security rules and environment variables, and a **Backups** page for restore/delete.
  Its Animations Advanced curves now have structured Spring (Damping
  0.01–5/Stiffness 1–10000) and Cubic Bézier (x1 y1 x2 y2) editors, list
  named `animation.springs.*`/`animation.beziers.*` presets, and keep the
  preset list and raw Custom… fallback. Activated on 2026-12-25 in system
  `lv9b41cw…` with no failed units. On 2026-12-25 the duplicate
  `[effects] cursor = 'trail'` managed override was cleared;
  `umbriel-settings.toml` is empty, current values live in `config.d/` as the
  Nix defaults, and the live config was reloaded and validates. Its Cursors
  page has a
  Cursor effect dropdown (`Off`, `glow`, `trail`, `trail-path`, plus custom
  cursor presets/pools from `umbriel effects --json`) that writes
  `[effects] cursor` to `umbriel-settings.toml`. Shared overrides are symlinked from
  `home/apps/umbriel/umbriel-settings.toml`; `Mod+Shift+Z` toggles the app
  open/closed (re-running it closes the open window) and its window rule floats
  at 1080x920 like Noctalia Settings; Displays has an Auto max button for the
  highest refresh at the current resolution; Noctalia's built-in `umbriel`
  template is enabled, writing `~/.config/umbriel/noctalia.toml` so the app and
  compositor colors match Noctalia; the `umbriel_settings` user template
  (`home/apps/noctalia/umbriel-settings-palette.json`) renders Noctalia's full
  palette to `~/.config/umbriel/noctalia-palette.json`, which Umbriel Settings
  reads directly (falling back to `noctalia.toml`). Luciole uses Noctalia's
  built-in `luciole` template (`~/.config/luciole/colors.toml`); docx files
  without embedded previews show Breeze-Dark's document icon. Luciole
  `settings.toml` is repo-symlinked (`home/apps/luciole/settings.toml`) with
  picker list view, no preview, last folder; window rules open main at the 0.5
  extent and float the chooser at 50% × 70%.
  Per-machine display overrides
  resolve `~/.config/umbriel/umbriel-outputs.toml` to the repo's gitignored
  `config.d/outputs.local.toml` (seeded from the tracked `outputs.toml`
  default). The fork also updates `xsettingsd.conf` for
  icons/cursors. Icons/cursors/default apps are app-owned: `home/dconf.nix` no
  longer sets icon/cursor keys, and `home/xdg.nix` no longer uses
  `xdg.mimeApps`; defaults live in `home/apps/mimeapps.list`.
- `scripts/output-refresh.sh` was removed; output/refresh overrides are owned
  by `umbriel-settings` and Niri Displays (`home/apps/umbriel/config.d/outputs.local.toml`).
  `scripts/desktop/niri-output-save` persists Niri changes there and renders
  `~/.config/niri/outputs.kdl`; home-manager activation re-renders it on rebuild.
  The patched Niri Displays plugin is maintained by us via the small upstream
  patch file; the rest of the plugin comes from the pinned community source.
- `docs/umbriel-keybinds.md` is the current Umbriel keymap and lists where the
  Niri bindings differ or omit unsupported actions. `docs/ARCHITECTURE.md`
  points here.
- Noctalia's cheatsheet uses two pinned community plugins: in Niri,
  `kenn/keybind-cheatsheet` (patched locally in `home/noctalia-plugins.nix`
  for Niri `optional=true` includes) reads
  `~/.config/niri/config.kdl` and its includes (`binds.kdl`,
  `niri-settings.kdl`); in Umbriel, `soul/umbriel-keybinds` reads
  `~/.config/umbriel/config.toml` with `scan_includes = true`, following
  `config.d/keybinds.toml`. `config.toml` includes
  `sessions/${XDG_CURRENT_DESKTOP}.toml` to select the bar widget (fallback
  `sessions/.toml` is Umbriel), and `widget.keybinds` must stay out of
  `state/settings.toml` so the session include wins. The `# Umbriel Config GUI
  keybind groups:` marker in `home/apps/umbriel/config.toml` carries the
  group/order mapping and must be updated when moving binds between groups.
  `~/.config/niri/binds.kdl` is reseeded if missing or empty and migrates the
  old Umbriel-cheatsheet shortcut to `kenn/keybind-cheatsheet`.
- Validate with `umbriel config validate -c home/apps/umbriel/config.toml`;
  reload normal rules with `umbriel msg config-reload`; autostart and
  `[[workspace]]` changes need a session restart.
- Noctalia layer rules (bar/panel blur) are ported to Umbriel in
  `home/apps/umbriel/config.d/window-rules.toml`; normal window rules are
  mirrored too.
- `home/apps/umbriel/config.d/outputs.toml` is the tracked default; per-machine
  display state lives in the gitignored `outputs.local.toml` beside it and is
  seeded by Home Manager activation when missing. It is the target of
  `~/.config/umbriel/umbriel-outputs.toml`, the `umbriel-settings` Displays
  page, Niri Displays via `niri-output-save`, and Niri Settings. Do not mark
  tracked files skip-worktree: mutable skip-worktree state inside the flake
  source causes nix-direnv narHash mismatches after commits. The Noctalia
  greeter reads the tracked default at Nix build time; Umbriel itself reloads
  display changes immediately.

### Fonts (Word / Office documents)

- `modules/theming.nix` installs Carlito, Caladea and Liberation from nixpkgs
  and adds fontconfig aliases for the Windows families: Arial -> Liberation
  Sans, Times New Roman -> Liberation Serif, Cambria -> Caladea, and
  Calibri / Aptos / Aptos Display / Calibri Light -> Carlito.
- These are metric-compatible substitutes, so Word tables, spacing and page
  breaks stay put. No font binaries are committed; Nix supplies them. Aptos
  and Calibri Light have no exact metrics clone, so they are close but not
  pixel-identical.
- OnlyOffice runs in a sandbox and resolves families through the host
  fontconfig, so it picks up the aliases. It ignores the NixOS system font
  list directly (its scanner skips symlinked fonts); do not add MS font
  files back just for it.

### Firefox

- Firefox Sync is the source of truth: bookmarks, passwords, addresses/cards,
  add-ons, tabs and synced preferences. Do not disable Firefox Accounts, the
  password manager, or autofill.
- `modules/desktop/firefox.nix` applies NixOS policies: telemetry/studies/Pocket
  off, DDG default + Nix package/wiki aliases, Firefox View off, search
  suggestions off, download prompt, sponsored content off, Pywalfox extension
  installed.
- No managed Firefox profile. Current profile:
  `~/.config/mozilla/firefox/2sy5tvzm.default`.
- Noctalia `pywalfox` community template is enabled in
  `home/apps/noctalia/state/settings.toml`; Noctalia is the native host.
  Restart Firefox once after the first apply.
- The policy values are locked; changing them inside Firefox will not stick.

### OBS

- `modules/desktop/obs.nix` enables `programs.obs-studio` with the stock
  Wayland/GPU capture plugins (`wlrobs`, `obs-vaapi`, `obs-vkcapture`,
  `obs-pipewire-audio-capture`); OBS itself is the stock nixpkgs package.
- The old `obs-ai-matting`, `obs-backgroundremoval` overrides, the CUDA
  `onnxruntime`, the gcroots, `scripts/obs-cuda-cache.sh`,
  `docs/obs-cuda-cache.md` and the `cache.nixos-cuda.org` substituter were
  removed to keep first installs fast. The PhoneBox OBS page still works
  against OBS's WebSocket server.
- Restart OBS after a rebuild; a running instance does not load new plugins.

### fastfetch

- `home/apps/fastfetch/config.jsonc` (Gruvbox), symlinked in `home/files.nix`.
- Title uses `{user-name}@{host-name}` (`zhafrisbs@nixos-home` on desktop, `nixos-work` on laptop). Age, generation and local IP show real values.
- Logo uses top padding 5 so it sits centred between the SYSTEM header and screen line (one blank line above, none below).
- Keys are padded with trailing spaces; keep the padding when editing.
- The CPU line uses a command module, stripping `12th Gen ` / ` CPU @ ...`:
  `Intel(R) Core(TM) i5-12400F · 6C/12T · 4.40 GHz`.
- Not related to Stylix or Noctalia.

## Workflows

```fish
rebuild   # switch, PhoneBox sync
update    # bump PhoneBox, flake update, switch
pull      # git pull + switch
push      # commit all changes + push (git-sync.sh)
clean     # nh clean all --keep-since 7d --keep 3
```

`update` and `pull` also re-run `direnv export fish` after a flake change, so
the dev-shell rebuild happens in the command instead of the next prompt. A
plain `git pull` that changes `flake.lock` needs one `direnv reload`.

OpenCode maintenance agent: `.opencode/agents/maintenance.md` plus commands
`/fix`, `/update`, `/pull`, `/push`, `/verify` in `.opencode/commands/`.
`rebuild`, `update`, `pull`, and `push` save output to
`~/.cache/nixos-btw/last.log` and keep failures in `last-failure.log`; run `fix`
in fish to attach that log to the maintenance agent. `rebuild` also pipes its
terminal output through `scripts/repo/rebuild-output.py` for the formatted view
(the saved logs stay raw); preview a saved log with
`python3 scripts/repo/rebuild-output.py --color=always ~/.cache/nixos-btw/last.log`.
`/push` runs pre-push
verification, then commits by logical change and pushes. The agent can run
`git add`/`commit`/`push` when the task asks for it; it still cannot run
`sudo`, `activate.sh`, `nixos-rebuild`, `scripts/repo/git-sync.sh`, or
destructive commands, so switching stays manual. After fixes the agent
updates this handoff file (and adds recurring failure notes to the project
skill).

Manual helpers:

```bash
bash ~/nixos-btw/scripts/system/phonebox-sync
bash ~/nixos-btw/scripts/system/flatpak-sync                # install/update Flathub apps
bash ~/nixos-btw/scripts/system/sync-wallpaper.sh           # capture (default)
bash ~/nixos-btw/scripts/system/sync-wallpaper.sh --apply   # restore the repo image
bash ~/nixos-btw/activate.sh [host]
```

Verify before saying done:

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

## Cautions

- Never commit secrets. `~/.config/PhoneBox/config.json` contains the Discord
  client secret; `config.json.spotify.json`, `discord-token.json` and
  `lan-cert.pfx` are local. Portable tokens live on the Ventoy stick
  (`Nixos Files/secrets/`), never in git.
- Do not disable Firefox Sync/password manager/autofill.
- `Alt+F4` is the mic switch, not close-window; apps/games do not receive it.
- `Mod+Shift+R` is Niri resize, not reload. Use
  `niri msg action load-config-file`.
- GPU power limit never above 115 W. No CachyOS/lantian, no NUR, no VS Code;
  OpenCode is primary.
- Hostnames stay `nixos-home`/`nixos-work`; hardware UUIDs are per host.
- `fresh-install.sh` regenerates the host's `default.nix`; re-apply hand-added
  per-host settings after a reinstall.
- PhoneBox UI page/setting/shortcut edits revert on the next rebuild.
- Changing wallpaper is manual: run `scripts/system/sync-wallpaper.sh` to capture it,
  then `rebuild` to regenerate the Stylix palette, then `push`; on the laptop
  `pull` and `scripts/system/sync-wallpaper.sh --apply`.
- After the alias change, open a new fish shell so the new `rebuild` alias
  (no wallpaper capture) is active.
- Tailscale SSH is the only remote shell (OpenSSH server disabled). The short
  `nixos-home` on the host is `127.0.0.2`; use the FQDN or `100.x`.
- HTTPS certificates alone do not serve a page; `tailscale serve` does.
  `tailscale funnel` publishes a service to the internet; use only on purpose.
- The current flake is desktop-first; a server host still needs its own
  module/type handling.
- `graphify --code-only` indexes the shell/Python/Lua but has no Nix AST, so
  `.nix` modules are missing from its graph. Use `rg`/`read` for module wiring.
- HDR env is set by `hdr-env` at login only when `hdr-detect` sees an HDR
  display. On NVIDIA, sysfs EDID is empty, so detection uses the
  `NV_HDR_STATIC_METADATA` property. Re-login/restart the user session after
  hot-plugging (`hdr-env` runs before both Niri and Umbriel).

## Pending checks

- After the next reboot (2026-12-25 rebuild already active), confirm
  `udiskie`/UDisks mounts the labelled `games` partition at
  `/run/media/zhafrisbs/games` (not `games1`; no fstab entry), LUKS and
  NTFS/HFS partitions are skipped, and no user service errors; then confirm a
  hotplug drive mounts automatically.
- After the next rebuild, verify the keybind cheatsheets in both sessions:
  Niri's bar widget/`Mod+Shift+Slash` shows the live `~/.config/niri/config.kdl`
  (`binds.kdl` edits appear), and an Umbriel login shows
  `soul/umbriel-keybinds` reading `config.d/keybinds.toml`. Confirm the Niri
  panel stays responsive on the laptop (no PTI budget patch restored yet).
- After the next rebuild + `umbriel msg config-reload`, open Luciole and verify
  it opens at the middle 0.5 scrolling extent, and that a file picker opens
  floating centered at 50% × 70% in list view, no preview, last folder.
- After the next rebuild + `umbriel msg config-reload` (or re-login), open
  Umbriel Settings (Cursors) and verify the Cursor effect dropdown lists Off,
  Glow, Trail, and Trail path, that switching applies live, and that the
  default `trail` draws the tail behind the pointer.
- 2026-12-22 audit fixes activated on the desktop: `/boot` is
  `fmask=0077,dmask=0077`, keyboard layout renders into Niri/Umbriel/console,
  ZapFast is NVIDIA-only, `hdr-env` runs before Niri and Umbriel, Niri/Umbriel
  keybinds are updated, bootloader paths/backups are hardened, local
  bookmark/MangoHud files are seeded, and `gitleaks` is available for `push`.
  Laptop still needs a rebuild.

- After the next rebuild on the laptop: confirm the same Noctalia/desktop
  checks (`noctalia.service` unit, config validation, wallpaper
  `/etc/wallpapers/current.jpg`, greeter sync off, Nix Monitor update command,
  plugin watchers in `~/.local/share/noctalia/nix-plugins`, Niri/Umbriel
  sessions).

- After the next rebuild and reboot on the laptop: confirm greetd still starts
  with the mkstemp greeter hook, `systemctl cat tailscaled-autoconnect` shows
  `Restart=on-failure`, and run `scripts/system/noctalia-reset.sh` once on
  Umbriel to confirm Noctalia restarts without `niri msg`.

- The 2026-12-21 `update` activated
  `sg5jhxwfars6mr07cb62g8nps4xlzd0c` and printed the kernel/GPU reboot hint.
  After a normal reboot, confirm `/run/current-system` equals
  `/run/booted-system`, Secure Boot is enabled, and no units failed.

- After a Niri re-login: `systemctl --user is-active noctalia.service` is
  active and `systemctl --user cat noctalia.service` shows `Restart=always`;
  Niri no longer lists `noctalia` in autostart. Umbriel is already verified.
- Desktop Secure Boot is done and verified (SetupMode 0 / SecureBoot 1,
  bootctl `enabled (user)`, boots the signed fallback as `UEFI OS`). The
  board reports sbctl quirk FQ0001 (executes on policy violation); treat
  `bootctl status` as the source of truth. Enrollment is one-shot: the
  installer only enrolls while `/var/lib/sbctl/keys` is absent and does not
  abort when it prints "not in Setup Mode" — if a first rebuild misses Setup
  Mode, enroll manually with
  `sudo .../sbctl enroll-keys --microsoft --firmware-builtin`.
- After `rebuild` + reboot on both hosts: `systemd-analyze` should drop by
  ~9 s (wait-online 6.1 s + 3 s of Limine menu), the menu shows a 2 s
  countdown, and `systemctl status NetworkManager-wait-online` is inactive.
- The wizard's signed Secure Boot path (`--fresh` with the firmware in Setup
  Mode) still needs one real fresh install to be proven end-to-end. Both
  current hosts boot signed Limine, but that does not prove the live-ISO flow.
- Laptop warning cleanup: after `rebuild` + reboot, expect `Version string` 0,
  mDNS 0, `Permission denied` 0, `gcr-prompter` 0, `gkr-pam` 1 (expected),
  and no failed units. The boot-entry cleanup removes the old NixOS
  systemd-boot entries on the laptop; see README **Bootloader** for the
  fallback tradeoff.
- `rebuild`, then verify Firefox policies in `about:policies`, that Sync is
  still signed in, and that Pywalfox colours apply.
- After `rebuild`, verify Umbriel 1.1.0 (from the flake input) starts as the
  greeter and session; `umbriel config validate` passed and both toplevels
  built on 26.11 at flake input `886b5df`.
- Test wallpaper capture/apply on the laptop (`push`/`pull`).
- Test PhoneBox Page 4 Discord controls on the phone; pair the laptop and
  enter the per-machine Discord credentials.
- Test `Alt+F4` with Discord and TeamSpeak in a call; keep both apps unmuted
  in-app.
- Laptop hibernation passed on 2026-12-21: the image restored, the lock screen
  and session returned, and no units failed. Test the desktop separately after
  checking that its swap is at least as large as RAM.
- Two earlier laptop boots started with a wrong date (5 November, with some
  2017 entries), although the current RTC is correct. Check once after a cold,
  offline boot; if it repeats, inspect the CMOS battery/firmware.
- The generated Stylix palette is dark green for the current wallpaper; if it
  looks bad, re-add `base16Scheme = ./catppuccin-mocha.yaml;` in
  `modules/theming.nix`.
- Laptop has no TeamSpeak; Spotify account integration is not done.
- Noctalia state has both HDMI-A-1 and eDP-1 entries; harmless.
- Tailscale SSH is available; the OpenSSH server is disabled. Re-enable
  `services.openssh` in a host only if ordinary SSH is needed.
- If the PhoneBox settings/panel should open in a browser from the phone, run
  `tailscale serve --bg 8765`; the HTTPS certificate alone does not serve a page.
- Both hosts are on Tailscale now; the laptop is `nixos-work`
  (`100.100.239.6`) with key expiry disabled. On a fresh install,
  `activate.sh` restores `tailscale_authkey` from the Ventoy stick, so the
  desktop logs in with no manual `tailscale up`.
- After the next rebuild: verify `tailscale-watchdog.timer` is active and
  `tailscale-watchdog.service` has run cleanly.

## Next project: second-hand server

- Not started; no parts or host added.
- The flake is desktop-first: `modules/default.nix` imports desktop, gaming
  and home for every host. `profiles/*-none` only sets `gpu = "none"`; it does
  not make a headless server.
- A server host needs a server module or a host-type condition that skips
  Niri/Noctalia/apps/gaming, plus the normal `activate.sh` host, hardware
  config, hostname and CI additions.
- The profile system already covers Intel/AMD CPUs with no GPU (`intel-none`,
  `amd-none`).
- Tailscale SSH can provide remote access.

## Where things live

- `modules/system`, `modules/hardware`, `modules/desktop`, `modules/gaming`,
  `modules/home.nix`, `modules/options.nix`, `modules/theming.nix`
- `hosts/intel-nvidia`, `hosts/intel-nvidia-laptop`, `profiles/`
- `home/cli.nix`, `home/files.nix`, `home/phonebox.nix`, `home/opencode.nix`,
  `home/niri/`, `home/apps/`
- `modules/desktop/firefox.nix` (Firefox policies)
- `modules/system/network.nix` (Tailscale SSH, firewall)
- `scripts/system/sync-wallpaper.sh`, `scripts/system/phonebox-sync`,
  `scripts/system/noctalia-export`, `scripts/system/noctalia-diff`,
  `scripts/system/noctalia-reset.sh`, `scripts/repo/update-phonebox.sh`,
  `activate.sh`
- `pkgs/phonebox-agent`
- `flake.nix`, `local.nix`, `README.md`, `docs/ARCHITECTURE.md`,
  `docs/inspiration.md`, `AGENTS.md`
- CI: `.github/workflows/check.yml` (palette build + eval + lint)

## New-session checklist

1. `cd ~/nixos-btw && git status && git log --oneline -5`
2. `bash scripts/repo/opencode-skills.sh --check-vendor`
3. Read this file, `README.md`, `docs/ARCHITECTURE.md`, `AGENTS.md`
4. Use Ponytail; do not add unrequested abstraction or inputs
5. Verify with the commands above, then update this handoff if the state
   changed.
