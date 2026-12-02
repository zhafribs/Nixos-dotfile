# NixOS flake — HP OMEN 15-ce0xx (and other machines)

Portable, per-host NixOS configuration. The **host** file picks the CPU/GPU
profiles, the **modules** stay machine independent,
[`nixos-hardware`](https://github.com/NixOS/nixos-hardware) supplies the
hardware quirks, and **home-manager** manages app configs/dotfiles.

This folder (`~/nixos-btw`) is the single source of truth. It is a normal
flake workflow: `/etc/nixos` is **not used** and can stay untouched.
If an earlier version of this setup symlinked `/etc/nixos` here, restore it
once:

```bash
sudo rm /etc/nixos && sudo mv /etc/nixos.bak /etc/nixos
```

## Current machine

| Part | Model |
| --- | --- |
| CPU | Intel Core i7-7700HQ (4C/8T, Kaby Lake) |
| iGPU | Intel HD Graphics 630 |
| dGPU | NVIDIA GeForce GTX 1050 Mobile (GP107M, Pascal, 4 GB) |
| Display | Internal panel wired to the **Intel** GPU (Optimus, no MUX) |
| RAM / Disk | 32 GB / 477 GB NVMe |
| Wi-Fi / Ethernet | Intel (iwlwifi) / Realtek (r8169) |
| Boot | UEFI + systemd-boot |

Because there is no MUX, the machine uses **PRIME render offload**: niri and
Noctalia run on the Intel GPU, games render on the GTX 1050 and are copied to
the panel. The Pascal profile selects the **NVIDIA 580 LTSB** driver (the last
branch that supports GTX 10xx), with closed kernel modules.

## Layout

```
nixos-btw/
├── flake.nix                 # nixpkgs + nixos-hardware + home-manager
├── flake.lock
├── current-host              # host used by activate.sh
├── activate.sh               # nixos-rebuild switch --flake
├── modules/
│   ├── system.nix            # boot, Nix, network, locale, users, CLI tools
│   ├── desktop.nix           # niri + Noctalia shell + Noctalia greeter, PipeWire, Bluetooth, power, fwupd
│   ├── gaming.nix            # Steam, Proton-GE, MangoHud, Goverlay, GameMode, Gamescope
│   └── home.nix              # home-manager wiring
├── home/
│   ├── default.nix           # per-user config + dotfile symlinks
│   └── apps/                 # real, editable app configs (MangoHud, ...)
├── hosts/
│   └── omen/
│       ├── default.nix       # nixos-hardware profiles + bus IDs + host settings
│       └── hardware-configuration.nix
├── examples/                 # host templates for other CPU/GPU combinations
├── scripts/
│   ├── new-host.sh           # bootstrap a machine (generates hardware config)
│   └── opencode-setup.sh     # re-install the OpenCode MCP servers/plugin
└── README.md
```

## Apply / switch

```bash
bash ~/nixos-btw/activate.sh
```

This runs `nixos-rebuild switch --flake ~/nixos-btw#omen` (flakes are enabled
on the fly even if the running system does not have them yet). Rebuild directly
at any time with:

```bash
sudo nixos-rebuild switch --flake ~/nixos-btw#omen
```

Reboot after a kernel or GPU driver change.

## Reinstall after disk damage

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
   **regenerate the hardware file**: the UUIDs in the repo belong to the old
   disk.

   ```bash
   sudo nixos-generate-config --root /mnt --show-hardware-config \
     > ~/nixos-btw/hosts/omen/hardware-configuration.nix
   ```

4. Install:

   ```bash
   sudo nixos-install --flake ~/nixos-btw#omen
   ```

5. Reboot, log in, restore your home backup.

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

3. Rebuild once.

If `~/.config/<app>` already exists, home-manager keeps it as
`~/.config/<app>.hm-backup` and replaces it with the symlink. See
`home/apps/README.md`.

## Desktop: niri + Noctalia

- **Compositor**: `niri` (scrollable tiling Wayland compositor) from nixpkgs.
- **Shell**: Noctalia (`github:noctalia-dev/noctalia`, `cachix` branch),
  autostarted by niri. Bars, launcher, notifications, lock screen, OSD, etc.
- **Login screen**: **Noctalia Greeter** on greetd
  (`services.displayManager.noctalia-greeter`). SDDM and KDE Plasma are gone.
- **XWayland**: enabled explicitly (the niri module leaves it off) so Steam and
  X11 games work.

The niri config lives in `home/apps/niri/config.kdl` and is symlinked to
`~/.config/niri` by home-manager. Edit it normally; niri reloads on save.

Default apps mirror CachyOS's `cachyos-hypr-noctalia` set, adapted to niri:
**kitty** (terminal), **Dolphin** (files), **GNOME Text Editor**, **GNOME
Notes**, **GNOME Calculator**, **qview** (images), Firefox, and btop. Noctalia
templates theme kitty/GTK/Qt from the wallpaper palette.

| Key | Action |
| --- | --- |
| `Mod+Return` | kitty terminal |
| `Mod+E` | Dolphin |
| `Mod+T` | GNOME Text Editor |
| `Mod+N` | GNOME Notes |
| `Mod+C` | GNOME Calculator |
| `Mod+W` | Firefox |
| `Ctrl+Shift+Escape` | btop (in kitty) |
| `Mod+Space` | Noctalia launcher |
| `Mod+Z` | Noctalia settings |
| `Mod+X` | Noctalia control center |
| `Mod+A` | notifications |
| `Mod+Shift+W` | wallpaper panel |
| `Mod+V` | clipboard history |
| `Mod+Alt+C` | session menu |
| `Mod+O` | niri overview |
| `Alt+Tab` | Noctalia window switcher |
| `Mod+Shift+L` | lock screen |
| `Mod+Q` | close window |
| `Mod+1..9` | workspaces |

Noctalia's own settings are configured in its UI and stored at runtime
(`~/.local/state/noctalia`). The greeter keyboard layout follows
`my.keyboardLayout`; its cursor theme is Bibata.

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

Then reload niri for new window rules/keybinds:

```bash
niri msg action load-config-file
```

Extra binds: `Mod+Shift+Return` fastfetch, `Mod+P` color picker,
`Mod+Tab` Noctalia window switcher.

## Hardware profiles (using it on another PC)

The variation lives in `hosts/<name>/default.nix`. Pick the
`nixos-hardware` modules for the machine:

| CPU / GPU combination | Imports |
| --- | --- |
| Intel CPU (microcode, iGPU) | `common-cpu-intel` |
| AMD CPU (microcode) | `common-cpu-amd` |
| AMD GPU / APU | `common-gpu-amd` |
| NVIDIA only | `common-gpu-nvidia-nonprime` |
| Intel iGPU + NVIDIA (Optimus) | `common-gpu-nvidia` + `hardware.nvidia.prime.*BusId` |
| AMD APU + NVIDIA | `common-gpu-nvidia` + `amdgpuBusId` |
| Laptop extras | `common-pc-laptop` |
| SSD (fstrim) | `common-pc-ssd` |
| Desktop base | `common-pc` |

Search every profile at <https://github.com/NixOS/nixos-hardware>; specific
laptops are exported as `nixos-hardware.nixosModules.<vendor>-<model>`. This
machine uses `omen-15-ce002ns` (Kaby Lake + Pascal NVIDIA + laptop + SSD).

`examples/` has ready-to-copy hosts:

- `examples/amd-desktop.nix` — AMD CPU + AMD GPU
- `examples/nvidia-desktop.nix` — Intel CPU + NVIDIA-only
- `examples/amd-nvidia-laptop.nix` — AMD APU + NVIDIA hybrid

### Add a new machine

On the target machine (with this folder copied/cloned):

```bash
bash ~/nixos-btw/scripts/new-host.sh my-laptop
# edit hosts/my-laptop/default.nix: uncomment the right profiles
bash ~/nixos-btw/activate.sh my-laptop
```

`new-host.sh` runs `nixos-generate-config`, creates the host file and updates
`current-host`. The flake discovers every directory in `hosts/` automatically.

### NVIDIA driver notes

- **GTX 10xx / Pascal or older**: `hardware.nvidia.open = false` and the
  `legacy_580` branch (the Omen profile does this).
- **GTX 16xx / RTX 20xx (Turing) and newer**: `hardware.nvidia.open = true`.
- Kernel: `pkgs.linuxPackages` (LTS) by default; set `my.kernel = "latest"`
  only if the driver supports it.

## Gaming

Installed: Steam (32-bit), Proton-GE, MangoHud, **Goverlay**, vkBasalt,
GameMode, Gamescope (plus a “Steam” Gaming Mode login session), ProtonUp-Qt,
Lutris, Heroic, Winetricks, Protontricks, `vulkan-tools`, `mesa-demos`.

Steam is wrapped with the PRIME offload variables, so the client and every game
it launches use the discrete GPU. On machines without PRIME the wrapper is a
no-op.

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
- Verify the GPU: `nvidia-smi`, `nvidia-offload glxinfo -B`.

## Update

```bash
nix flake update --flake ~/nixos-btw
bash ~/nixos-btw/activate.sh
```

## OpenCode integrations

These live in the user's OpenCode config, not in NixOS. Installed globally:

- **GitMCP** — `https://gitmcp.io/docs` (remote MCP, query any GitHub repo)
- **Context7** — `https://mcp.context7.com/mcp` (remote MCP, library docs)
- **Ponytail** — `@dietrichgebert/ponytail` plugin

Config: `~/.config/opencode/opencode.json`. Re-install on another machine:

```bash
bash ~/nixos-btw/scripts/opencode-setup.sh
```

## Troubleshooting

- **Black screen after switching to NVIDIA**: pick the previous generation in
  the systemd-boot menu; check `journalctl -b -1 -u display-manager`.
- **Steam uses the iGPU**: confirm `hardware.nvidia.prime.offload.enable` is
  true in the host, or prefix the game with `nvidia-offload %command%`.
- **Existing app config replaced by a symlink**: the original was kept as
  `~/.config/<app>.hm-backup`.
- **Wrong GPU driver branch**: set `hardware.nvidia.open` / `package` in the
  host (see `examples/nvidia-desktop.nix`).
