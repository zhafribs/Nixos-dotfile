# Desktop, theming, apps, and gaming

Home-manager dotfiles, the Umbriel + Noctalia desktop, theming, CLI tools, gaming, and printing.

See also: [Architecture](ARCHITECTURE.md) · [Where to edit](where-to-edit.md) · [OpenCode](opencode.md).

## App configs / dotfiles (home-manager)

Apps you configure later are managed with home-manager. The real files live in
`home/apps/` **inside this repo**, and home-manager symlinks the app's config
directory into `~/.config`:

```
home/apps/MangoHud/MangoHud.conf
        ↓ symlink
~/.config/MangoHud -> ~/nixos-btw/home/apps/MangoHud
```

Why the directory and not the file: apps often save by replacing the file
atomically, which would break a file-level symlink. A directory symlink keeps
every save inside the repo.

This means:

- edit the config normally (or let the app/GUI write it) — no rebuild needed;
- the change is stored in `~/nixos-btw` (commit/back it up like code);
- the same config moves to another PC with the repo.

Add a new app:

1. `mkdir -p ~/nixos-btw/home/apps/<app>` and add its config file(s).
2. In `home/default.nix` add:

   ```nix
   xdg.configFile."<app>".source =
     config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/<app>";
   ```

3. Rebuild once: `bash ~/nixos-btw/activate.sh`.

If `~/.config/<app>` already exists, home-manager keeps it as
`~/.config/<app>.hm-backup` and replaces it with the symlink. See
`home/apps/README.md`.

Exception: niri is generated from `home/niri/*.nix`; only its live pieces
(`noctalia.kdl`, `scripts/`) stay symlinked from `home/apps/niri/`.
Noctalia's `config.toml` is rendered and validated by the upstream Home
Manager module, so edit `home/apps/noctalia/config.toml` and rebuild; its
runtime state (`home/apps/noctalia/state/settings.toml`) and palette templates
remain live-symlinked.

## Desktop: Niri, Umbriel + Noctalia

> **Currently enabled:** Umbriel and Niri. Umbriel is the default greeter
> session; Niri is enabled on both hosts via `my.compositors.niri.enable` in
> `modules/compositors/niri.nix`. The Steam Gaming Mode session is disabled in
> `modules/gaming/steam.nix`; enable it and rebuild to restore it.

- **Compositors**: Umbriel is the default greeter session; Niri (scrollable
  tiling Wayland compositor) is enabled on both hosts behind
  `my.compositors.niri.enable`.
- **Umbriel**: the default greeter session. Its config entry point is
  `home/apps/umbriel/config.toml`, with the tables split into
  `home/apps/umbriel/config.d/`; its keymap is in
  [`docs/umbriel-keybinds.md`](umbriel-keybinds.md). Bundled cursor effect
  presets (`glow`, `trail-path`) are included from
  `/run/current-system/sw/share/umbriel/effects/cursor/`; `trail` is a local
  copy in `home/apps/umbriel/effects/trail/` whose shader is shifted from the
  pointer hotspot to the cursor center. The default `[effects] cursor = "trail"`
  lives in `config.d/effects.toml`.
- **Umbriel Settings**: `umbriel-settings` (our `zhafribs/umbriel-settings`
  fork of theblack-don's app) provides the GUI for Umbriel settings and builds
  against the vendored Noctalia UI 5.8.0 C++ library. Its
  window floats at 1080×920 and `Mod+Shift+Z` toggles it open/closed. Display
  changes have a **Try** mode with a detached 30 s automatic rollback (Keep /
  Go back), pending edits survive closing through drafts and Apply opens a
  review screen first, and Rules & Devices / Backups pages cover layer rules,
  scratchpads, input devices, security rules, environment variables and
  timestamped backup restore/delete. Animations has structured **Spring**
  (Damping/Stiffness) and **Cubic Bézier** (x1 y1 x2 y2) curve editors in
  Advanced, lists named `animation.springs.*`/`animation.beziers.*` presets,
  and keeps the preset list and raw **Custom…** fallback. Window Rules and
  Displays refresh live from `umbriel
  outputs`/`umbriel windows` and can pick the focused window or layer
  surfaces. Noctalia's
  built-in `umbriel` template is enabled, so Umbriel's colors follow Noctalia's
  wallpaper palette; the `umbriel_settings` user template renders Noctalia's
  full palette to `~/.config/umbriel/noctalia-palette.json`, which Umbriel
  Settings reads directly (falling back to `noctalia.toml` when missing).
  Shared
  overrides live in `home/apps/umbriel/umbriel-settings.toml` and stay empty
  so Reset falls back to the base defaults in `home/apps/umbriel/config.d/`
  (tuned animation springs, effects, input, cursor and hot corners);
  per-machine display overrides live in
  `home/apps/umbriel/config.d/outputs.local.toml` (also exposed as
  `~/.config/umbriel/umbriel-outputs.toml`; not shared defaults). It also owns icon,
  cursor/effect, and default-app edits (GTK/Qt/xsettingsd/GSettings,
  `[effects] cursor`, and `home/apps/mimeapps.list`).
- **Luciole**: the file manager uses Noctalia's built-in `luciole` template
  (`~/.config/luciole/colors.toml`); docx files without embedded previews
  show Breeze-Dark's document icon. `home/apps/luciole/settings.toml` is
  symlinked to `~/.config/luciole/settings.toml` (the app follows symlinks on
  save) and sets the picker to list view, no preview, last folder. Umbriel/Niri
  open the main window at the middle 0.5 extent and float the picker centered
  at 50% × 70%.
- **Niri Settings**: `niri-settings` (`zhafribs/niri-settings`) is the Niri
  equivalent of Umbriel Settings, bound to `Mod+Shift+Z` in Niri. It is built
  with the vendored Noctalia UI 5.6.0 C++ library, palette, sidebar/cards
  layout, and controls matching Umbriel Settings, and covers the
  full Niri 26.04 config schema (input, layout, appearance, animations,
  gestures, recent windows, environment, debug), plus outputs, autostart and
  managed KDL sections (window/layer rules, workspaces, keybinds). It validates
  and saves overrides to `~/.config/niri/niri-settings.kdl` (included with
  `include "niri-settings.kdl" optional=true`) and reloads Niri; its Keybinds,
  Autostart, and Rules & KDL pages show the active entries from `config.kdl`
  before the managed override editors. Keybinds are editable in
  `~/.config/niri/binds.kdl` (seeded once from `home/niri/binds/*.nix`, then
  read/written by Niri Settings; grouped chord-badge cards, search, inline edit
  card, staged add/remove into the review); startup commands are edited as
  managed command/shell lists with drag reorder, delete and add inputs, while
  inherited commands stay read-only. Rules & KDL has Window/Layer/Workspace
  tabs with managed block cards (multiline KDL editor, duplicate, reorder,
  delete) and inherited config.kdl rules with Copy to managed. The app now
  mirrors Umbriel Settings' structure: grouped sidebar, Overview dashboard,
  page/section search with pinned shortcut pills, advanced details, color
  swatches, multiline KDL editors, a draggable display arrangement canvas with
  snapping and per-output cards (Auto max, scale, rotation, position,
  focus-at-startup, VRR off/on/on-demand, backdrop/background colors,
  per-output hot corners) plus saved display profiles (Apply when the matching
  monitor set is connected, or an Auto-switch watcher when displays plug/unplug;
  a systemd user service `niri-settings-profiles.service` keeps the watcher
  running after reboot). Keybinds add shortcut recording, duplicate-chord
  conflict badges, a niri action picker and bind-property controls (overlay
  title, repeat, allow-when-locked, allow-inhibiting, cooldown). Rules & KDL
  adds open-window/layer pickers and a rule builder. There is a **Config files**
  page (read-only for Nix-store symlinks), an **Import & Export** bundle page
  with preview/backup/rollback, a first-run **Welcome** page, a **Check** page
  (and backend `--check`) for validation/include/duplicate-chord/missing-program
  diagnostics with fix hints, a visual hot-corners preview, animation motion
  presets with per-animation duration/easing, cubic-bezier and spring editors
  (damping-ratio/stiffness/epsilon), and Backups **Diff**
  previews with the newest 30 snapshots kept per file. Display
  changes have a **Try** mode with a detached 30 s automatic rollback (Keep / Go
  back, display-only pending edits), drafts survive closing, Apply opens a
  review screen (also Ctrl+S), Displays and Keybinds refresh live every 1.5 s,
  the **Backups** page restores/deletes timestamped snapshots, and the Keybinds
  file button opens `binds.kdl` through GIO. Its colors use the separate
  `niri_settings` Noctalia user template rendered to
  `~/.config/niri/noctalia-palette.json`; Displays writes
  `~/.config/niri/outputs.kdl`.
- **Shell**: Noctalia (`github:noctalia-dev/noctalia`, `cachix` branch)
  managed by the upstream Home Manager module, which validates `config.toml`
  and wraps the package with plugin PATH deps. Started as a systemd user
  service by both sessions and restarted on exit.
  Bars, launcher, notifications, lock screen, OSD, etc.
- **Login screen**: **Noctalia Greeter** on greetd
  (`services.displayManager.noctalia-greeter`). SDDM and KDE Plasma are gone.
- **XWayland**: enabled in `modules/compositors/common.nix` so Steam and X11
  games work under either compositor.
- **Keyring**: GNOME Keyring (libsecret) with **Seahorse** for inspecting and
  managing stored passwords/keys.
- **Flatpak**: `services.flatpak` is enabled, so Flatpak apps and runtimes work
  without extra setup.
- **OBS Studio**: installed for screen recording and streaming.
- **RustDesk**: the upstream `rustdesk-unattended-wayland` 1.5.3 build. It
  captures via DRM/KMS instead of the portal because niri's GNOME portal
  backend provides `ScreenCast` but not `RemoteDesktop`
  (`rustdesk/rustdesk#16077`). `rustdesk.service` runs the capture service;
  the tray app starts from Niri/Umbriel. This also works at the greetd login
  screen. How the DRM capture, `uinput`, sudo shim and config handoff work:
  [docs/rustdesk.md](rustdesk.md).

The niri config is generated from `home/niri/*.nix`: `settings.nix` (input,
output, layout, motion defaults, autostart), `binds/` (keybinds as data), and
`rules.nix` (window/layer rules). Home Manager renders them to
`~/.config/niri/config.kdl`. `settings.nix` owns
`layout.always-center-single-column` and the Niri-supported Umbriel motion
springs (workspace-switch, window-open, window-close, window-movement,
window-resize, overview-open-close; all damping-ratio 1.0, epsilon 0.0001),
which `niri-settings` layers overrides on top of. Umbriel's cursor trail,
window-open zoom style/scale, windows-drag physics, border/opacity-only
springs, separate overview workspace curve and global smooth curve have no
Niri equivalent and are ignored. Edit the `.nix` files and rebuild;
`home/apps/niri/noctalia.kdl` stays a live symlink because Noctalia rewrites
the palette and theme values.

`Mod+Ctrl+D` spawns Discord on the current workspace.

Per-machine output modes live in the gitignored
`home/apps/umbriel/config.d/outputs.local.toml`, seeded from the tracked
`outputs.toml` default. Both the Noctalia `monitor` widget (`Mod+Z` > Bar) and
the `umbriel-settings` Displays page add `[output.*]` overrides there (the app
writes to `~/.config/umbriel/umbriel-outputs.toml`, which symlinks to the repo
local-state file). The Displays page also has an **Auto max**
button for the highest refresh at the current resolution. With no mode,
Umbriel uses the monitor's preferred one and the greeter leaves the refresh
alone; after a pick in `umbriel-settings` or Noctalia's monitor widget, run
`rebuild` to update the Niri output file (Umbriel itself reloads the mode
immediately, and the greeter picks the new rate at its next start).

Niri uses the Noctalia **Niri Displays** plugin (`raycursive/niri-displays`) in
the bar and panel; its bar widget shows the output's refresh rate (for example
`75Hz`). Its changes are handled by a local patch
(`patches/noctalia-niri-displays.patch`): each successful change runs
`niri-output-save`, which updates
`home/apps/umbriel/config.d/outputs.local.toml` (including `enabled`, mode,
position, scale, and transform) and renders the live
`~/.config/niri/outputs.kdl` include. A rebuild also re-renders `outputs.kdl`
from the local state (falling back to the tracked `outputs.toml` default when
the local file is absent). The patched widget hides itself outside a
Niri session so the shared Noctalia bar stays clean in Umbriel.
`[output.eDP-1]` only sets the laptop panel's scale.

That file is local state and is gitignored, so widget picks never dirty the
flake source tree or cause nix-direnv narHash mismatches. On a fresh clone,
Home Manager activation seeds `outputs.local.toml` from the tracked
`outputs.toml` default; edit the local file directly for machine-specific
changes. The Noctalia Greeter matches the session without a per-host setting:
before greetd starts, `scripts/system/greeter-config.py` (as
`systemd.services.greetd.preStart`) renders
`/var/lib/noctalia-greeter/greeter.toml` from the Nix base settings plus the
per-output refresh rates in `outputs.local.toml` (read through
`~/.config/umbriel/umbriel-outputs.toml`), so every host's login screen uses
the refresh rate its session picked. A host can still pin one explicitly with
`services.displayManager.noctalia-greeter.settings.output.refresh_rate`, which
wins over the session mode.

Focus follows the mouse, which may scroll the view up to 30% of the screen
width to bring a partially visible window into focus
(`focus-follows-mouse max-scroll-amount="30%"`); windows further out are
ignored. Pointer warping is off by default; add `warp-mouse-to-focus` in
`home/niri/settings.nix` (or use `warp-mouse-to-focus mode="center-xy"`) if
you want it.

Default apps mirror CachyOS's `cachyos-hypr-noctalia` set, adapted to Niri and Umbriel:
**kitty** (terminal), **Dolphin** (files), **GNOME Text Editor**, **GNOME
Notes**, **GNOME Calculator**, **qview** (images), Firefox, btop, OBS Studio,
Seahorse, **LocalSend** (LAN file transfer), **RustDesk** (unattended
Wayland/DRM build), and **Proton Drive** (sync engine + tray GUI).
Noctalia templates theme kitty/GTK/Qt from the wallpaper palette. Dolphin
stays the file manager: it is the most feature-complete of the listed options
and is already the MIME handler and udiskie target. Walker would duplicate
Noctalia's launcher; superfile is a TUI companion, not a replacement.

Brightness uses DDC/CI on external monitors (`hardware.i2c.enable`, user in
`i2c`/`video`, Noctalia `enable_ddcutil = true`); laptops still use the sysfs
backlight. After changing groups or adding a monitor, re-login and run
`ddcutil detect`.

ZapFast, LocalSend (`--hidden`), RustDesk (`--tray`), and the Proton Drive GUI
start at login in the tray. LocalSend and Proton Drive wait for Noctalia's
`org.kde.StatusNotifierWatcher` before starting; without it they give up on
the tray and open a window. The Proton Drive sync engine runs as the
`proton-sync.service` user unit.

Keep **one** Proton Drive launcher. Leave the app's own
**Settings → "Open Proton Drive when I log in"** off; Umbriel already starts
it after the tray host exists. Two launchers start the app before the tray is
ready, then the second instance pokes the first with `show-request` and opens
the window.

Niri follows Umbriel's keymap and formula wherever Niri has an equivalent
action; see `home/niri/binds/` and the differences listed in
[`docs/umbriel-keybinds.md`](umbriel-keybinds.md).

### Umbriel session

Umbriel is the default greeter session. It autostarts the tray apps; Noctalia
runs as a systemd user service (shared with Niri). Edit the tables under
`home/apps/umbriel/config.d/` (the entry point is `config.toml`), or use the
**Umbriel Settings** GUI (`umbriel-settings`, toggled with `Mod+Shift+Z`);
validate with `umbriel config validate -c home/apps/umbriel/config.toml`.
Shared GUI overrides go to `umbriel-settings.toml`; per-machine display overrides go to
`config.d/outputs.local.toml`. The map follows one
rule: **Mod looks, Ctrl moves, Alt handles tabs/floats, Shift is the workspace
layer**. The full map, wheel pairs and unbound actions are in
[`docs/umbriel-keybinds.md`](umbriel-keybinds.md).

Umbriel's own startup keybind overlay is off (`show_cheatsheet = false`);
Noctalia's `soul/umbriel-keybinds` plugin provides the keybind bar widget and
the `Mod+Shift+Slash` panel, reading the live Umbriel config and includes.
In the Niri session, config.toml includes `sessions/${XDG_CURRENT_DESKTOP}.toml`
so the bar widget becomes `kenn/keybind-cheatsheet:keybinds` and
`Mod+Shift+Slash` opens `kenn/keybind-cheatsheet:cheatsheet`, reading the live
`~/.config/niri/config.kdl` (including `binds.kdl` and `niri-settings.kdl`).

Power: Noctalia locks at 5 minutes and does not suspend on idle. Closing the
lid suspends (ignored while docked); a short power-button press suspends and
holding it powers off. `Mod+Shift+S` locks and suspends, and `Mod+Shift+H`
hibernates. Hibernate resumes through
`boot.resumeDevice`, derived from the first swap partition, so swap must be at
least as large as RAM.

Noctalia's own settings are configured in its UI and stored at runtime
(`~/.local/state/noctalia`). The greeter keyboard layout follows
`my.keyboardLayout`; its cursor theme is Bibata.

The wallpaper lives in `home/apps/noctalia/wallpapers/current.jpg` and is exposed
at `/etc/wallpapers/current.jpg`. It is synced manually: run
`scripts/system/sync-wallpaper.sh` (same as `--capture`; double-click works) to copy
whatever Noctalia is showing into the repo, and `--apply` to point Noctalia
back at the repo image and reapply its templates. `rebuild`, `update`, `pull`
and `activate.sh` do not touch it. `push` moves the image to the other machine.
Stylix generates its palette from the same image, so starship and the fonts
follow it; kitty/GTK/Qt/btop use Noctalia's own palette. A solid `color:#...`
wallpaper cannot be stored as an image, so it is left alone.

Boot is Catppuccin Mocha and does not follow the desktop wallpaper: Limine
uses the NixOS Catppuccin wallpaper with a matching palette, and Plymouth
shows the systemd boot log in the Catppuccin Mocha console palette.

### CachyOS look (ported)

The Noctalia bar layout, wallpaper/palette, session actions, and theme
templates are ported from `CachyOS/cachyos-hypr-noctalia`. Kitty, btop, GTK,
Qt, Dolphin/KDE and MIME defaults live under `home/apps/` and `home/config/`.

Noctalia's runtime Settings state overrides `home/apps/noctalia/config.toml`;
rebuild after changing the declared config, and run this once to prune stale
wallpaper/greeter/plugin-setting overrides while keeping bar, widget, and
lockscreen state (it backs up the state and restarts the shell):

```bash
bash ~/nixos-btw/scripts/system/noctalia-reset.sh
```

`noctalia-export` prints the effective config with credential-like keys
removed (including the opencode-go-usage `api_key`, which `--credentials omit`
does not hide); `noctalia-diff` shows runtime overrides on top of the
declarative config.

Then rebuild and reload niri for new window rules/keybinds:

```bash
bash ~/nixos-btw/activate.sh
niri msg action load-config-file
```

### Theming, CLI and dev tooling

- **Stylix** generates its base16 palette from the wallpaper and supplies
  system fonts (JetBrains Mono Nerd Font, Noto Sans/Serif/Emoji) and the Bibata
  cursor. Noctalia still owns kitty/GTK/Qt/btop colors because those configs
  are symlinked from `home/apps/`.
- **Office fonts**: `modules/theming.nix` adds Carlito, Caladea and Liberation
  from nixpkgs and aliases the Windows families (Arial, Times New Roman,
  Calibri, Aptos, Cambria) to their metric-compatible substitutes, so Word
  documents keep their layout. The font files come from nixpkgs, not the repo.
- **CLI**: Fish + Starship, zoxide (`cd`), fzf + fd, bat, lsd,
  direnv + nix-direnv, and `nh`. Fish aliases include `cat`→bat, `top`→btop,
  `rebuild` / `update` (which call `activate.sh` so the correct host is
  detected; `update` also bumps the pinned PhoneBox agent), `pull` (status,
  fast-forward pull, then rebuild), and `push` (commit all changes and push
  with `git-sync.sh`). `clean` runs
  `nh clean all --keep-since 7d --keep 3`.
- **CLI extras**: `nix-ld` for downloaded/prebuilt binaries, `, <package>`
  (nix-index-database) to run a package without installing it, and weekly
  `nh clean --keep-since 7d --keep 3` instead of age-only garbage collection.
- **Repo tooling**: `nix fmt` (Alejandra), `nix develop` (alejandra, statix,
  deadnix, nh, nom, glow, gitleaks), `nix flake check --no-build`, and
  `nix run nixpkgs#statix -- check .`. `gitleaks detect --source .` scans the
  repo for committed secrets. If `ftpmirror.gnu.org` is down, run
  `scripts/repo/nix-source-fallback.sh /tmp/build.log` to import the failed GNU
  tarballs from `ftp.gnu.org`/`kernel.org`, then rebuild.
- **CI**: `.github/workflows/check.yml` runs on every push and pull request;
  it evaluates and lints the hosts. `update.yml` updates the lock weekly;
  `format.yml` is a manual formatter. The full system build stays local because
  GitHub runners lack the disk for the Steam/NVIDIA/KDE closure.

## Gaming

Installed: Steam (32-bit), Proton-GE, Proton-CachyOS (SLR), MangoHud,
**Goverlay**, vkBasalt, vkSumi, Korthos low latency layer, `qt6pas` (Goverlay's
Qt6 Pascal runtime), GameMode, Gamescope (plus a “Steam” Gaming Mode login
session), ProtonPlus, Lutris, Heroic, Winetricks, Protontricks, `vulkan-tools`,
`mesa-demos`. vkSumi and Korthos are registered under
`/etc/vulkan/implicit_layer.d`; both stay opt-in via `ENABLE_VKSUMI=1` and
`LOW_LATENCY_LAYER=1` (Goverlay sets those for its preview/launch options).

Proton-GE and Proton-CachyOS (SLR) are declared through
`programs.steam.extraCompatPackages`, so they show up in Steam's compatibility
drop-down. Both track the newest stable release in nixpkgs, which `update.yml`
refreshes weekly. nixpkgs picks the x86_64 or aarch64 build automatically;
Proton is GPU-agnostic, and the PRIME wrapper below handles NVIDIA.

On hybrid laptops Steam is wrapped with the PRIME offload variables, so the
client and every game it launches use the discrete GPU. On machines without
PRIME the wrapper is a no-op.

Unmounted internal filesystems are auto-mounted at login and on hotplug by
`udiskie`/UDisks at `/run/media/<username>/<label>` (or the filesystem UUID
when unlabeled); a polkit rule lets the active local user mount
system-internal filesystems without a prompt. UDisks-ignored partitions (ESP,
recovery, RAID/LVM), LUKS, and NTFS/HFS filesystems are skipped by default to
avoid dual-boot/hibernation mount errors. Removable media keeps udiskie's
normal automount. The current drive labelled `games` therefore still lands at
`/run/media/<username>/games`, where Steam keeps its `SteamLibrary`.

HDR is auto-detected at login by `hdr-env`: it checks the monitor EDID on
AMD/Intel, or the NVIDIA HDR static metadata property when sysfs EDID is
empty, and exports `DXVK_HDR`, `PROTON_ENABLE_HDR` and `ENABLE_HDR_WSI` only
when an HDR display is connected. `hdr-detect` prints the result. The current
monitor is SDR, so the variables stay unset. After hot-plugging an HDR
display, restart the user session (re-login) and relaunch Steam;
`systemctl --user restart hdr-env` only affects future unit activations.

Useful Steam launch options:

```text
mangohud %command%
gamemoderun mangohud %command%
gamescope -W 1920 -H 1080 -r 60 -f -- %command%
ENABLE_VKBASALT=1 %command%
```

- **Goverlay** configures MangoHud via the symlinked
  `~/.config/MangoHud/MangoHud.conf` (stored in the repo); it comes from the
  pinned `nixpkgs-unstable` input (2.1.1) because 26.11 still packages 1.9.4.
  CPU power monitoring works without Goverlay's pkexec prompt because a NixOS
  udev rule makes `intel-rapl*/energy_uj` user-readable.
- For non-Steam launchers: `nvidia-offload lutris`, `nvidia-offload heroic`.
  On AMD hybrid machines use `DRI_PRIME=1` instead.
- Verify the GPU: `nvidia-smi`, `nvidia-offload glxinfo -B`.
- Flatpak apps are listed in `scripts/data/flatpak-apps.txt` and installed with
  `flatpak-sync` (user install, Flathub). No apps are currently listed.

## Printing (Brother MFC-J3540DW)

The default queue is `Brother_MFC_J3540DW_HQ`, using Brother's vendor PPD over
`ipps://Brother%20MFC-J3540DW._ipps._tcp.local/` with `BRResolution=Normal`
(300 dpi) and `BRMonoColor=FullColor`. The vendor CUPS filter is hard-capped at
A4 300 dpi: a 600 dpi raster (`4960x7014`) crashes it, and `Fine` only sets
`PRINTQUALITY=HIGH` on the same 300 dpi raster while printing slowly.

The vendor driver, the AUR/Gutenprint checks and the driverless 600 dpi test
are documented in [printing.md](printing.md). Scanning is only the
printer's own SMB "Scan" profile; there is no PC-side SANE setup.
