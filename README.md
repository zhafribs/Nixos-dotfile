# NixOS flake — one repo, any CPU/GPU

[![check](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml/badge.svg)](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml)
[Documentation](https://zhafribs.github.io/Nixos-dotfile/)

Portable, per-machine NixOS configuration. A **profile** describes the CPU,
GPU and form factor; `activate.sh` detects the current machine, writes the
matching profile into a host folder, and builds it. Only the hardware that is
actually present is enabled.

> **First time here?** Read **[INSTALL.md](INSTALL.md)**. It is written for a
> normal user: copy-paste steps for an existing NixOS install or a fresh ISO
> install, with no Nix knowledge assumed.

This folder (`~/nixos-btw`) is the single source of truth. It is a normal flake
workflow: `/etc/nixos` is **not used** and can stay untouched. If an earlier
version of this setup symlinked `/etc/nixos` here, restore it once:

```bash
sudo rm /etc/nixos && sudo mv /etc/nixos.bak /etc/nixos
```

## One-command install

Already on NixOS:

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh
```

Fresh install from the NixOS ISO (partition and mount `/mnt` first):

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
bash ~/nixos-btw/install.sh --fresh
```

`install.sh` installs the OpenCode skills, detects the CPU/GPU, creates
`hosts/<profile>`, and rebuilds. The manual equivalent is:

```bash
bash ~/nixos-btw/activate.sh
```

The config name is the detected profile:

```bash
sudo nixos-rebuild switch --flake "path:$HOME/nixos-btw#intel-nvidia"
sudo nixos-rebuild switch --flake "path:$HOME/nixos-btw#intel-nvidia-laptop"
```

Useful commands:

```bash
bash ~/nixos-btw/activate.sh --list        # profiles + hosts + disk match
bash ~/nixos-btw/activate.sh --detect      # show detected CPU/GPU/profile
bash ~/nixos-btw/activate.sh intel-nvidia  # force a profile
bash ~/nixos-btw/activate.sh --regenerate  # re-run nixos-generate-config
bash ~/nixos-btw/activate.sh --host pc2 --profile amd-amd
```

`activate.sh` refuses to switch a host whose disk UUIDs do not match the
current machine (unless `--force` is passed), so accidentally building the
laptop config on the desktop cannot reformat or misconfigure anything.

## Current machines

| Host / config | Hostname | CPU | GPU | Form |
| --- | --- | --- | --- | --- |
| `intel-nvidia` | `nixos-home` | Intel Core i5-12400F (Alder Lake, no iGPU) | NVIDIA GeForce RTX 4060 (Ada, 8 GB) | Desktop |
| `intel-nvidia-laptop` | `nixos-work` | Intel Core i7-7700HQ (Kaby Lake) | Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus) | Laptop |

`local.nix` holds the shared username, timezone, and Git identity. Each host
sets its own `networking.hostName`; existing hosts keep their name, and
`install.sh --fresh` prompts for a name on a new install.

The desktop uses the production NVIDIA driver with **open** kernel modules.
The laptop uses **PRIME render offload**: Umbriel and Noctalia run on the Intel GPU,
games render on the GTX 1050, and the Pascal branch (`legacy_580`, closed
modules) is selected automatically.

Kernel policy is also automatic: the desktop gets `performance`
(Zen/Stable/LTS), the laptop gets `legacy` (LTS only).

### Tailscale

`services.tailscale` is enabled with `openFirewall = true`, and OpenSSH is
enabled. `nixos-home` is on the tailnet; PhoneBox works over Tailscale on port
8766. Tailscale SSH is enabled (`tailscale up --ssh`), so the Tailscale path
needs no SSH key pair. HTTPS certificates are enabled in the tailnet, but no
`tailscale serve` is configured: the `*.ts.net` name has no web server until
`tailscale serve --bg 8765`. Do not use Funnel unless you intend to publish a
service. The laptop joins with `sudo tailscale up --ssh`; non-interactive
login can use a Tailscale auth key stored in sops.

### Secrets (sops-nix)

`sops-nix` is enabled. Encrypted secrets live in `secrets/secrets.yaml` and
decrypt at activation to `/run/secrets/<name>`. Recipients are in `.sops.yaml`
(user age key + host keys); the private key is
`~/.config/sops/age/keys.txt` and is not committed. Edit with
`sops secrets/secrets.yaml`, then declare the key under `sops.secrets` in
`modules/system/secrets.nix`. Copy the age key to any other host that must
decrypt, or add its SSH host key to `.sops.yaml` and run
`sops updatekeys secrets/secrets.yaml`.

## Bootloader

`my.boot.loader` defaults to **Limine**. On the next rebuild, Limine installs
to the ESP at `/boot`, adds a `Limine` UEFI boot entry, and puts it first in the
firmware boot order. The old systemd-boot files stay on the ESP, so the
firmware boot menu can still start the previous generation if Limine has a
problem.

On the laptop, `hosts/intel-nvidia-laptop` removes the stale NixOS
systemd-boot entries (`/boot/loader/entries/nixos-*.conf`) once Limine is the
active loader, to silence `systemd-logind` version warnings. The old
`Linux Boot Manager` fallback therefore has no NixOS entries on the laptop;
use Limine or a live USB. The desktop keeps the entries.

Do not reboot until the rebuild finishes successfully. If Limine fails to boot,
open the firmware boot menu and pick the old `Linux Boot Manager` entry, or use
a NixOS live USB.

Switch a host back with:

```nix
my.boot.loader = "systemd-boot"; # or "grub"
```

### Other operating systems (auto-detected)

`scripts/detect-boot-entries.py` runs during every `activate.sh` /
`nixos-rebuild switch` from `boot.loader.limine.extraInstallCommands`. It:

- scans every EFI System Partition on every attached disk
- mounts each one read-only
- appends entries to `/boot/limine/limine.conf`

Detected bootloaders:

- Windows (`EFI/Microsoft/Boot/bootmgfw.efi`)
- CachyOS / other Limine (`EFI/limine/limine_x64.efi`)
- systemd-boot, GRUB, rEFInd
- UKIs under `EFI/Linux/*.efi`
- generic `EFI/BOOT/BOOTX64.EFI` fallback

Entries use the **GPT partition UUID**, so they work across disks and partition
numbers. The NixOS ESP is skipped except for Windows on the same ESP. CachyOS
appears as `CachyOS` and opens its own Limine menu, so its kernels and snapshots
stay managed by CachyOS.

Connect the other SSD before running `activate.sh`. If you add or move an OS,
run it again to refresh the entries. No other-OS password is needed: the scan is
read-only, and only your normal sudo password is used for the rebuild.

NixOS Limine and CachyOS both use the firmware entry name `Limine`. The last
installer wins that entry; keep the old `Linux Boot Manager` entry as a
fallback.

## Profiles

The flake targets `x86_64-linux` (Intel/AMD CPUs and GPUs). A profile is a
small file in `profiles/` containing the matching `nixos-hardware` imports plus
`my.hardware` options:

| Profile | CPU | GPU | Form |
| --- | --- | --- | --- |
| `intel-intel` | Intel | Intel iGPU / Arc | Desktop |
| `intel-intel-laptop` | Intel | Intel iGPU | Laptop |
| `intel-amd` | Intel | AMD | Desktop |
| `intel-amd-laptop` | Intel | AMD dGPU | Laptop |
| `intel-nvidia` | Intel | NVIDIA | Desktop |
| `intel-nvidia-laptop` | Intel | NVIDIA dGPU (Optimus) | Laptop |
| `amd-intel` | AMD | Intel Arc | Desktop |
| `amd-intel-laptop` | AMD | Intel dGPU | Laptop |
| `amd-amd` | AMD | AMD GPU/APU | Desktop |
| `amd-amd-laptop` | AMD | AMD GPU/APU | Laptop |
| `amd-nvidia` | AMD | NVIDIA | Desktop |
| `amd-nvidia-laptop` | AMD | NVIDIA dGPU (Optimus) | Laptop |
| `intel-none` | Intel | none / VM | Desktop |
| `amd-none` | AMD | none / VM | Desktop |

Hybrid machines are named after the **discrete** GPU. The integrated GPU is
described separately by `my.hardware.intelIgpu` / `amdIgpu`, which the
activation script fills in from detection.

### What gets opted out

Everything hardware-specific is conditional, so unrelated pieces stay off:

- no NVIDIA GPU → NVIDIA modules are never imported, no driver installed;
- no Intel iGPU (e.g. i5-12400F) → no Intel GPU/media packages;
- no AMD GPU → no AMD firmware/media stack;
- desktop → no laptop services (`common-pc-laptop`);
- Pascal/Maxwell/Kepler → the right legacy NVIDIA branch and closed modules;
- Turing or newer → production driver + open kernel modules;
- a discrete GPU on a laptop → PRIME offload and `nvidia-offload`.

## Kernel policy

The kernel set is chosen from the profile's hardware, not hand-picked per host:

- `performance` — desktop with a known modern GPU: Zen default, Stable and LTS
  fallbacks.
- `balanced` — laptop, or brand-new/unknown hardware: Stable default, LTS
  fallback.
- `legacy` — Pascal/Maxwell/Volta NVIDIA: LTS only.

Override a host with `my.kernelPolicy = "balanced";` in its `default.nix` when
the automatic choice is not what you want.

## How a host is put together

```
profiles/intel-nvidia-laptop.nix   # static: nixos-hardware imports + CPU/GPU/form
        ↓ imported by
hosts/intel-nvidia-laptop/profile.nix   # generated: detected bus IDs + generation
        ↓ imported by
hosts/intel-nvidia-laptop/default.nix   # user preferences (username, gaming, ...)
        ↓
modules/hardware/                  # turns options into NixOS settings
```

Only `profile.nix` and `hardware-configuration.nix` are machine-generated.
`default.nix` is yours: set the username, timezone, gaming, etc. there. The
kernel policy is automatic; override it only if needed.

- `hosts/<name>/hardware-configuration.nix` — disks/filesystems, generated by
  `nixos-generate-config`. Regenerate with `--regenerate`.
- `hosts/<name>/profile.nix` — generated on every activation: imports the
  profile and records detected bus IDs and NVIDIA generation.
- `hosts/<name>/default.nix` — human-editable host settings.

## Layout

```
nixos-btw/
├── flake.nix                 # nixpkgs + nixos-hardware + home-manager + stylix
├── flake.lock
├── local.nix                 # shared username, timezone, git identity
├── current-host              # last activated host (reused when it matches this disk)
├── install.sh                # one-command installer (existing NixOS or --fresh)
├── activate.sh               # detect + create host + nixos-rebuild switch
├── INSTALL.md                # copy-paste install guide for normal users
├── AGENTS.md                 # project skill policy (Ponytail + verification)
├── handoff.md                # current state for new sessions
├── mfc-j3540dw.md            # Brother printer notes + driverless 600 dpi test
├── statix.toml               # lint config
├── .envrc                    # `use flake` for direnv/nix-direnv
├── .github/workflows/        # eval, lint, sops, update, format
├── .opencode/
│   └── skills/nixos-btw/     # project skill loaded when working here
├── docs/
│   ├── _config.yml           # GitHub Pages site config
│   ├── index.md              # Pages landing page
│   ├── INSPIRATION.md        # reference NixOS/Niri/Noctalia repos and ideas
│   ├── ARCHITECTURE.md       # module map and where to add things
│   ├── obs-cuda-cache.md     # OBS CUDA cache: save, publish, check, fetch
│   ├── rustdesk.md           # unattended RustDesk: DRM/KMS, uinput, sudo shim
│   └── umbriel-keybinds.md   # Umbriel formula, current map and free slots
├── modules/
│   ├── default.nix           # domain import hub
│   ├── options.nix           # my.* options
│   ├── system/               # kernel, boot, Nix, network, users, locale, services, packages
│   ├── hardware/             # hardware options, GPU, NVIDIA
│   ├── desktop/              # Niri, Umbriel, greeter, Noctalia, audio, services, apps, OBS
│   ├── gaming/               # Steam/Proton and performance tools
│   ├── theming.nix           # Stylix palette, fonts, cursor
│   ├── rustdesk.nix          # RustDesk service
│   └── home.nix              # home-manager wiring
├── profiles/
│   ├── intel-nvidia.nix
│   ├── intel-nvidia-laptop.nix
│   ├── amd-amd.nix
│   └── ...                   # every CPU/GPU/form combination
├── hosts/
│   ├── intel-nvidia/
│   │   ├── default.nix
│   │   ├── profile.nix       # generated
│   │   └── hardware-configuration.nix
│   └── intel-nvidia-laptop/
├── home/
│   ├── default.nix           # per-user import hub
│   ├── files.nix             # app config symlinks kept in the repo
│   ├── noctalia.nix          # Noctalia config/state/plugins
│   ├── desktop-entries.nix   # ZapFast launcher override
│   ├── dconf.nix             # GNOME app settings
│   ├── cli.nix               # fish, starship, zoxide, fzf, bat, lsd, direnv, nh, tools
│   ├── opencode.nix          # HM-managed OpenCode config + curated skills
│   ├── opencode-AGENTS.md    # global OpenCode instructions
│   ├── niri/                 # niri settings/rules and binds/
│   └── apps/                 # real, editable app configs (incl. umbriel/)
└── scripts/
    ├── lib.sh                # detection + host helpers
    ├── detect-hardware.sh    # CPU/GPU/form-factor detection
    ├── new-host.sh           # create a named host
    ├── detect-boot-entries.py # scan ESPs and add other-OS Limine entries
    ├── opencode-skills.json  # checked-in skill repo + curated skill manifest
    ├── opencode-skills.sh    # clone/update/check the OpenCode skill repos
    ├── opencode-setup.sh     # sync the vendor skill repos
    ├── update-phonebox.sh    # bump the pinned PhoneBox PC agent release
    ├── phonebox-sync         # apply shared pages, shortcuts and settings
    ├── sync-wallpaper.sh     # capture/apply the Noctalia wallpaper for the repo
    └── ...
```

The flake discovers every directory in `hosts/` automatically, so the config
name is simply the directory name.

## First install / reinstall after disk damage

The repo contains the whole system. The only things that are **not** in it are
user data and secrets (SSH keys, browser profiles, the signed-in Proton
session), so keep a backup of `~` too.

1. Boot the NixOS 26.11 ISO and connect to the network.
2. Clone the private repo (GitHub login is required — token or SSH key):

   ```bash
   nix-shell -p git
   git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
   ```

3. Partition and format the new disk (EFI `/boot`, ext4 `/`, swap), then
   generate the hardware file for **this** disk:

   ```bash
   sudo nixos-generate-config --root /mnt --show-hardware-config \
     > ~/nixos-btw/hosts/intel-nvidia/hardware-configuration.nix
   ```

   (Use `hosts/intel-nvidia-laptop` or your profile name if this machine is
   not the desktop. The file name in `hosts/` is the flake config name.)

4. Install:

   ```bash
   sudo nixos-install --flake "path:$HOME/nixos-btw#intel-nvidia"
   ```

5. Reboot, log in, restore your home backup.

## Using it on another PC / laptop

On the target machine (with this folder copied/cloned):

```bash
bash ~/nixos-btw/activate.sh --detect      # check detection first
bash ~/nixos-btw/activate.sh               # auto-create/use hosts/<profile>
```

Or create a host with an explicit name and profile:

```bash
bash ~/nixos-btw/scripts/new-host.sh work-pc amd-amd-laptop
bash ~/nixos-btw/activate.sh work-pc
```

If two machines share the same profile, the second one gets a suffixed host
name (`intel-nvidia-1a2b3c4d`) automatically instead of overwriting the first
machine's disk configuration. Use `--host` if you prefer a name.

### OBS AI Matting cache (CUDA hosts)

The desktop's OBS uses a locally built CUDA ONNX Runtime for `obs-ai-matting`
and the old `obs-backgroundremoval` fallback. A second CUDA PC can skip the
~2.5 h ONNX Runtime compile by fetching the shared 279 MB cache. Full command
guide and recovery cases: [docs/obs-cuda-cache.md](docs/obs-cuda-cache.md).

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash scripts/obs-cuda-cache.sh fetch
bash ~/nixos-btw/activate.sh
```

`fetch` works out a fingerprint from the custom ONNX Runtime/plugin outputs,
downloads the matching release from the public `zhafribs/obs-cuda-cache`
repository, verifies the release's `.sha256`, and extracts it to
`~/obs-cuda-cache`. If no release matches that build, it falls back to the
legacy tagged release and then Google Drive and warns; neither fallback
contains a different build's paths, so the host still compiles. `activate.sh`
detects the cache directory and passes it plus `cache.nixos-cuda.org` to the
first switch.

The current build's cache is `obs-cuda-cache-9dff8c8e298d` (2026-12-09). The
fingerprint is exact-build, not a flake commit: the 2026-12-08 `nix flake
update` bumped `glibc-locales` from 2.44-57 to 2.44-79, which changed the
ONNX Runtime derivation and therefore the key. The old
`obs-cuda-cache-95829fb8888c` release could not be substituted, so that host
compiled ORT again. Publish the new key after every lock bump.

- [All cache releases](https://github.com/zhafribs/obs-cuda-cache/releases)
- [Google Drive fallback](https://drive.google.com/file/d/1BQKZY1ofs5VDZuCOdVHcEnSdr8o1Soa7/view)
- The cache lives in the public `zhafribs/obs-cuda-cache` repository because
  `Nixos-dotfile` is private.
- The release tag is a **fingerprint** of the custom ORT/plugins, not a flake
  commit. A newer nixpkgs/ORT produces a different fingerprint.
- The cache contains only the custom ONNX Runtime + OBS plugins; CUDA/cuDNN
  come from the official `cache.nixos-cuda.org` (configured in the flake).
- Without the cache, or with no external cache at all, a CUDA host compiles
  ONNX Runtime from source (about 2.5 h).
- The cache is for CUDA hosts (Turing and newer). The Pascal laptop uses the
  CPU plugin and does not need it.
- Cachix is not used for this, and the flake configures no `zhafribs` cache:
  `cachix push` uploads the full ~5 GB closure and cannot upload the pruned
  279 MB cache.

### Updating the cache

When a nixpkgs, CUDA or plugin update changes the custom build, publish a new
release from the machine that has the build:

```bash
bash scripts/obs-cuda-cache.sh save      # build the pruned cache
bash scripts/obs-cuda-cache.sh publish   # fingerprint + upload to GitHub
```

`publish` computes the fingerprint, creates or updates the matching release
and uploads the tarball and checksum. No tag or hash needs editing by hand.
On another host, `fetch` computes the same fingerprint and downloads that
release; if it is missing, the host compiles ORT or uses the fallback.

A `nix flake update` can change the ORT even when the ORT version is
unchanged, because build inputs such as `glibc-locales` are part of the
derivation. The old release then misses; rebuild once and publish the new
key. The Google Drive file is a fixed legacy snapshot — `publish` does not
update it, so the GitHub release is the real cache.

Helpers:

```bash
bash scripts/obs-cuda-cache.sh key     # print the expected release tag
bash scripts/obs-cuda-cache.sh check   # is that release published?
```

### Detection details

`scripts/detect-hardware.sh` uses:

- `/proc/cpuinfo` for the CPU vendor;
- `lspci`/sysfs for GPU vendors and PCI bus IDs;
- `/sys/class/dmi/id/chassis_type` and battery presence for laptop vs desktop;
- the NVIDIA model name (`GTX 10xx`, `RTX 40xx`, ...) for the driver branch.

If the NVIDIA generation is misdetected (rare rebadged mobile GPUs), override
it for one run:

```bash
NVIDIA_GENERATION=pascal bash ~/nixos-btw/activate.sh
```

Accepted values: `auto`, `fermi`, `kepler`, `maxwell`, `pascal`, `volta`,
`turing`, `ampere`, `ada-lovelace`, `blackwell`.

### NVIDIA driver notes

| GPU generation | Driver branch | Open modules |
| --- | --- | --- |
| Fermi (GTX 4xx/5xx) | `legacy_390` | no |
| Kepler (GTX 6xx/7xx) | `legacy_470` | no |
| Maxwell (GTX 9xx) / Pascal (GTX 10xx) / Volta | `legacy_580` | no |
| Turing (RTX 20xx, GTX 16xx) and newer | `production` | yes |

`auto` assumes Turing or newer. This is only a fallback; `activate.sh` writes
the detected generation into `profile.nix`.

On a laptop with a MUX switch, set `my.hardware.nvidia.prime = false` in
`hosts/<name>/default.nix` to run NVIDIA-only instead of PRIME offload.

### Intel notes

`my.hardware.intelVaapiDriver` defaults to `iHD` (Broadwell and newer); use
`"i965"` for very old iGPUs. `my.hardware.intelComputeRuntime = "legacy"`
selects Intel's legacy OpenCL runtime for Gen8–Gen11 (the Omen host sets this
for Kaby Lake).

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

## Desktop: Niri, Umbriel + Noctalia

> **Currently enabled:** Umbriel only. The Niri session and the Steam Gaming
> Mode session are disabled in `modules/desktop/niri.nix` and
> `modules/gaming/steam.nix`; set their `enable` flags back to `true` to
> restore them, then rebuild.

- **Compositor**: `niri` (scrollable tiling Wayland compositor) from nixpkgs;
  its session is disabled for now.
- **Umbriel**: the enabled greeter session. Its config is
  `home/apps/umbriel/config.toml` and its keymap is in
  [`docs/umbriel-keybinds.md`](docs/umbriel-keybinds.md).
- **Shell**: Noctalia (`github:noctalia-dev/noctalia`, `cachix` branch),
  autostarted by niri. Bars, launcher, notifications, lock screen, OSD, etc.
- **Login screen**: **Noctalia Greeter** on greetd
  (`services.displayManager.noctalia-greeter`). SDDM and KDE Plasma are gone.
- **XWayland**: enabled explicitly (the niri module leaves it off) so Steam and
  X11 games work.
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
  [docs/rustdesk.md](docs/rustdesk.md).

The niri config is generated from `home/niri/*.nix`: `settings.nix` (input,
output, layout, autostart), `binds/` (keybinds as data), and `rules.nix`
(window/layer rules). Home Manager renders them to `~/.config/niri/config.kdl`.
Edit the `.nix` files and rebuild; `home/apps/niri/noctalia.kdl` and
`scripts/` stay live symlinks because Noctalia rewrites the palette and the
refresh script runs at login.

Discord is pinned to a named `discord` workspace by a window rule. `Mod+Ctrl+D`
launches Discord (or focuses the running instance); the rule places it on that
workspace.

Refresh rate is not hardcoded. `scripts/output-refresh.sh` runs at login and
picks the highest refresh rate for each monitor's current resolution. It
detects the session: Niri uses its IPC and re-applies on output changes;
Umbriel uses `wlr-randr` once at login and also pins the desktop HDMI output to
`1920x1080@75.003` in `home/apps/umbriel/config.toml`, so a config reload or
suspend cannot fall back to the preferred 60 Hz. That gives 75 Hz on the
desktop monitor and 60 Hz on the laptop panel with no per-machine setting. Run
it manually after connecting a new monitor if needed:

```bash
~/.config/niri/scripts/output-refresh.sh
```

The desktop `HDMI-A-1` output is pinned to 75 Hz for the same reason;
`[output.eDP-1]` only sets the laptop panel's scale.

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

Niri keybinds (when the Niri session is re-enabled; Umbriel has its own map in
the section below):

| Key | Action |
| --- | --- |
| `Mod+B` | Firefox |
| `Mod+E` | Dolphin |
| `Mod+T` | kitty terminal |
| `Mod+Y` | GNOME Text Editor |
| `Mod+N` | GNOME Notes |
| `Mod+C` | GNOME Calculator |
| `Ctrl+Shift+Escape` | btop (in kitty) |
| `Mod+Space` | Noctalia launcher |
| `Mod+Z` | Noctalia settings |
| `Mod+X` | Noctalia control center |
| `Mod+Shift+A` | notifications |
| `Mod+Shift+W` | wallpaper panel |
| `Mod+Shift+/` | keybind cheatsheet (Noctalia panel) |
| `Mod+V` | clipboard history |
| `Mod+Shift+Q` | session menu |
| `Mod+Ctrl+D` | Discord (opens on its workspace) |
| `Mod+O` | niri overview |
| `Alt+Tab` | Noctalia window switcher |
| `Mod+Shift+L` | lock screen |
| `Mod+Q` | close window |
| `Mod+1..9` | workspaces |

### Umbriel session

Umbriel is the alternative greeter session. It autostarts Noctalia and the same
tray apps. Edit `home/apps/umbriel/config.toml` and validate with
`umbriel config validate`. The map follows one rule: **Mod looks, Ctrl moves,
Alt handles tabs/floats, Shift is the workspace layer**. The full map, wheel
pairs and unbound actions are in
[`docs/umbriel-keybinds.md`](docs/umbriel-keybinds.md).

Umbriel's own startup keybind overlay is off (`show_cheatsheet = false`); the
Noctalia keybind bar widget and the `Mod+Shift+Slash` cheatsheet panel remain.

Power: Noctalia locks at 5 minutes, turns monitors off 30 seconds later, and
suspends at 30 minutes. Closing the lid suspends (ignored while docked); a
short power-button press suspends and holding it powers off. `Mod+Shift+S`
locks and suspends, `Mod+Shift+H` hibernates, `Mod+Shift+P` turns monitors off,
and `Mod+Alt+D` turns them back on. Hibernate resumes through
`boot.resumeDevice`, derived from the first swap partition, so swap must be at
least as large as RAM.

Noctalia's own settings are configured in its UI and stored at runtime
(`~/.local/state/noctalia`). The greeter keyboard layout follows
`my.keyboardLayout`; its cursor theme is Bibata.

The wallpaper lives in `home/apps/noctalia/wallpapers/current.jpg` and is exposed
at `/etc/wallpapers/current.jpg`. It is synced manually: run
`scripts/sync-wallpaper.sh` (same as `--capture`; double-click works) to copy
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

Noctalia's runtime Settings state overrides `home/apps/noctalia/config.toml`,
so after changing the declared config run this once (it backs up the state and
restarts the shell):

```bash
bash ~/nixos-btw/scripts/noctalia-reset.sh
```

Then rebuild and reload niri for new window rules/keybinds:

```bash
bash ~/nixos-btw/activate.sh
niri msg action load-config-file
```

Niri extras: `Mod+P` color picker, `Mod+Tab` Noctalia window switcher.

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
  `scripts/nix-source-fallback.sh /tmp/build.log` to import the failed GNU
  tarballs from `ftp.gnu.org`/`kernel.org`, then rebuild.
- **CI**: `.github/workflows/check.yml` runs on every push and pull request;
  it evaluates and lints both hosts and verifies `secrets/secrets.yaml` is
  sops-encrypted. `update.yml` updates the lock weekly; `format.yml` is a
  manual formatter. The full system build stays local because GitHub runners
  lack the disk for the Steam/NVIDIA/KDE closure.

## Gaming

Installed: Steam (32-bit), Proton-GE, Proton-CachyOS (SLR), MangoHud,
**Goverlay**, vkBasalt, GameMode, Gamescope (plus a “Steam” Gaming Mode login
session), ProtonPlus, Lutris, Heroic, Winetricks, Protontricks, `vulkan-tools`,
`mesa-demos`.

Proton-GE and Proton-CachyOS (SLR) are declared through
`programs.steam.extraCompatPackages`, so they show up in Steam's compatibility
drop-down. Both track the newest stable release in nixpkgs, which `update.yml`
refreshes weekly. nixpkgs picks the x86_64 or aarch64 build automatically;
Proton is GPU-agnostic, and the PRIME wrapper below handles NVIDIA.

On hybrid laptops Steam is wrapped with the PRIME offload variables, so the
client and every game it launches use the discrete GPU. On machines without
PRIME the wrapper is a no-op.

HDR is auto-detected at login by `hdr-env`: it checks the monitor EDID on
AMD/Intel, or the NVIDIA HDR static metadata property when sysfs EDID is
empty, and exports `DXVK_HDR`, `PROTON_ENABLE_HDR` and `ENABLE_HDR_WSI` only
when an HDR display is connected. `hdr-detect` prints the result. The current
monitor is SDR, so the variables stay unset. After hot-plugging an HDR
display, run `systemctl --user restart hdr-env` and relaunch Steam.

Useful Steam launch options:

```text
mangohud %command%
gamemoderun mangohud %command%
gamescope -W 1920 -H 1080 -r 60 -f -- %command%
ENABLE_VKBASALT=1 %command%
```

- **Goverlay** configures MangoHud via the symlinked
  `~/.config/MangoHud/MangoHud.conf` (stored in the repo).
- For non-Steam launchers: `nvidia-offload lutris`, `nvidia-offload heroic`.
  On AMD hybrid machines use `DRI_PRIME=1` instead.
- Verify the GPU: `nvidia-smi`, `nvidia-offload glxinfo -B`.
- Flatpak apps are listed in `scripts/flatpak-apps.txt` and installed with
  `flatpak-sync` (user install, Flathub). No apps are currently listed.

## Printing (Brother MFC-J3540DW)

The default queue is `Brother_MFC_J3540DW_HQ`, using Brother's vendor PPD over
`ipps://Brother%20MFC-J3540DW._ipps._tcp.local/` with `BRResolution=Normal`
(300 dpi) and `BRMonoColor=FullColor`. The vendor CUPS filter is hard-capped at
A4 300 dpi: a 600 dpi raster (`4960x7014`) crashes it, and `Fine` only sets
`PRINTQUALITY=HIGH` on the same 300 dpi raster while printing slowly.

The vendor driver, the AUR/Gutenprint checks and the driverless 600 dpi test
are documented in [mfc-j3540dw.md](mfc-j3540dw.md). Scanning is only the
printer's own SMB "Scan" profile; there is no PC-side SANE setup.

## Update

```bash
update
```

That checks the latest stable PhoneBox PC agent release, updates the pinned
package if needed, refreshes the flake inputs, and rebuilds. The manual
equivalent is:

```bash
bash ~/nixos-btw/scripts/update-phonebox.sh
nix flake update --flake ~/nixos-btw
bash ~/nixos-btw/activate.sh
```

PhoneBox's pages, shortcuts and display settings are shared through the repo
(`home/apps/phonebox/`). `activate.sh` applies them to each machine's
`~/.config/PhoneBox/config.json`; pairing, LAN, Discord credentials and other
secrets stay machine-local. If you pair the phone after a rebuild, apply them once with:

```bash
python3 ~/nixos-btw/scripts/phonebox-sync
```

## OpenCode integrations

OpenCode is managed declaratively by Home Manager in `home/opencode.nix`.

- **Config** — `~/.config/opencode/opencode.json`.
- **Global instructions** — `~/.config/opencode/AGENTS.md`, generated from
  `home/opencode-AGENTS.md`.
- **Skills** — `~/.config/opencode/skills/<id>` symlinks to the curated
  vendor repos. The complete repos live in
  `~/.config/opencode/skills-vendor/`.
- **Ponytail** — `@dietrichgebert/ponytail` plugin.
- **MCP** — GitMCP (`https://gitmcp.io/docs`), Context7
  (`https://mcp.context7.com/mcp`), and Firecrawl
  (`https://mcp.firecrawl.dev/v2/mcp`; keyless scrape/search/parse), all remote.
- **Project policy** — `~/nixos-btw/.opencode/skills/nixos-btw` plus
  `~/nixos-btw/AGENTS.md` enforce the project workflow and skill policy.

Installed repos: Ponytail, Graphify, API Anything, GitHub Spec Kit,
Superpowers, UI UX Pro Max, Caveman, Understand Anything, Matt Pocock Skills,
Archify, Impeccable, Humanizer, Agent Desktop, Addy Osmani Agent Skills,
Cloudflare Security Audit, RTK, and ECC (curated portable skills only).

Superpowers and the other collections are installed as skills only, not as
always-on plugins, so they do not fight Ponytail's ruleset. The Matt Pocock
collection is installed in full (stable skills), but it is TypeScript and
issue-tracker heavy; use only the entries relevant to this repo from the
`AGENTS.md` skill table. ECC is a full harness; only its portable skills are
installed, not its agents, commands, hooks, or beta OpenCode adapter.

The skill list is checked in at `scripts/opencode-skills.json`. Home Manager
owns the config and skill symlinks; `scripts/opencode-skills.sh --vendor-only`
only clones/updates the vendor repos. `install.sh` and `activate.sh` call it
automatically.

Before changing this repo, the project `AGENTS.md` requires:

```bash
bash ~/nixos-btw/scripts/opencode-skills.sh --check-vendor
```

If it fails, sync the vendor repos first:

```bash
bash ~/nixos-btw/scripts/opencode-skills.sh --vendor-only
```

Re-sync the vendor repos:

```bash
bash ~/nixos-btw/scripts/opencode-setup.sh
```

If an old hand-written `~/.config/opencode/opencode.jsonc` exists, Home Manager
moves it to `opencode.jsonc.hm-backup` on the first activation because
`.jsonc` takes precedence over the managed `opencode.json`.

`python3`, `uv`, and `pnpm` are in `modules/system/packages.nix` for the tool-backed
skills. The Spec Kit and Graphify CLIs install to `~/.local/bin/specify` and
`~/.local/bin/graphify`.

## Reference setups

[`docs/INSPIRATION.md`](docs/INSPIRATION.md) lists 13 NixOS/Niri/Noctalia
repos (spitfire05, ctknightdev, triplespike, Noctalia upstream, volnixos,
Atemo-C, niii-san, nixeljam, SunSinD, MonkyMars, Mohamed-Badry, izhrs,
MateusAquino) with the specific ideas worth borrowing and the ones to avoid.

## Troubleshooting

- **Wrong profile detected**: run `activate.sh --detect`; pass a profile
  explicitly (`activate.sh amd-nvidia-laptop`) or set `NVIDIA_GENERATION=...`.
- **“host belongs to a different disk”**: you are probably using a host created
  for another machine. Run without arguments to auto-create a suffixed host, use
  `--host <new-name>`, or `--force` if you really mean it.
- **Black screen after switching to NVIDIA**: pick the previous generation in
  the Limine menu; check `journalctl -b -1 -u display-manager`.
- **Steam uses the iGPU**: confirm `hardware.nvidia.prime.offload.enable` is
  true in the host (`nix eval .#nixosConfigurations.<host>.config.hardware.nvidia.prime.offload.enable`),
  or prefix the game with `nvidia-offload %command%`.
- **Existing app config replaced by a symlink**: the original was kept as
  `~/.config/<app>.hm-backup`.
- **Wrong NVIDIA driver branch**: set `my.hardware.nvidia.generation` in
  `hosts/<name>/default.nix`, or override `hardware.nvidia.open` /
  `hardware.nvidia.package`.
- **`dbus-broker` “Ignoring duplicate name …” lines**: the repo now uses the
  classic `dbus-daemon`, which ignores duplicate service files silently. If
  they return, D-Bus was switched back to `broker` (`services.dbus.implementation`).
- **CUPS `Unable to change ownership … Bad file descriptor`**: CUPS 2.4.20 on
  NixOS symlinked configs; the repo runs `cupsd` against `/var/lib/cups` with
  regular copies of `cupsd.conf` and `cups-files.conf`. If it returns, check
  those copies and the CUPS preStart script.
- **`gkr-pam: unable to locate daemon control file`**: harmless; the next
  lines show the stashed password and `gnome-keyring-daemon … unlocked keyring`.
  If the keyring prompts every boot, its password differs from the login
  password; change it in Seahorse or recreate `login.keyring`.
- **Avahi “another mDNS stack”**: laptop disables systemd-resolved mDNS
  (`services.resolved.settings.Resolve.MulticastDNS = false`); Avahi remains.
  The desktop still runs both.
- **`systemd-logind … Version string … is not a valid version`**: stale
  systemd-boot entries. The laptop removes them while Limine is active; the
  desktop keeps them (see **Bootloader**). The warnings are harmless.
- **ACPI/TPM, NVIDIA taint, CPU vulnerability lines**: firmware/hardware.
  ACPI/TPM is HP BIOS F.24; the laptop GTX 1050 is Pascal and must use the
  proprietary driver (`open = false`), so the taint is expected. The desktop
  RTX 4060 uses the open modules and does not taint. These are not failures.
## Migration note

The old host names were renamed to profile names:

| Old | New |
| --- | --- |
| `omen` | `intel-nvidia-laptop` |
| `msi-home` | `intel-nvidia` |

`activate.sh` still accepts `omen` and `msi-home` as aliases. Direct
`nixos-rebuild --flake .#omen` calls should use the new names (and `path:` if
the host files are not committed yet):

```bash
sudo nixos-rebuild switch --flake "path:$HOME/nixos-btw#intel-nvidia-laptop"
```
