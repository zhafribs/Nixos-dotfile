# NixOS flake — one repo, any CPU/GPU

[![check](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml/badge.svg)](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml)
[Documentation](https://zhafribs.github.io/Nixos-dotfile/)

Portable, per-machine NixOS configuration. A **profile** describes the CPU,
GPU and form factor; `activate.sh` detects the current machine, writes the
matching profile into a host folder, and builds it. Only the hardware that is
actually present is enabled.

> **First time here?** Read **[docs/install.md](docs/install.md)**. It is
> written for a normal user: copy-paste steps for an existing NixOS install or
> a fresh ISO install, with no Nix knowledge assumed.

This folder (`~/nixos-btw`) is the single source of truth. It is a normal flake
workflow: `/etc/nixos` is **not used** and can stay untouched. If an earlier
version of this setup symlinked `/etc/nixos` here, restore it once:

```bash
sudo rm /etc/nixos && sudo mv /etc/nixos.bak /etc/nixos
```

## Install

Run these commands as your normal user, not root. The scripts call `sudo` when
needed.

### Existing NixOS

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

This clones the repo to `~/nixos-btw` (or `NIXOS_DOTFILES_DIR`), temporarily
provides Git through `nix-shell` if it is missing, detects the CPU/GPU, creates
the matching host directory, installs the OpenCode skills, and runs
`nixos-rebuild switch`.

### Fresh NixOS from the live USB

Boot the NixOS 26.11 ISO in **UEFI mode**, connect to the internet, and open a
terminal on the live desktop:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

> **Warning:** `--fresh` erases the disk you select. Back up anything important
> first. Nothing is written until you type `ERASE` at the final summary.

No GParted or manual partitioning/mounting is needed. The wizard asks for:

1. Target disk (model, serial, and size shown; live boot media excluded)
2. Root filesystem: `ext4` (default), plain `btrfs`, `xfs`, or `f2fs`
3. EFI partition size in MiB
4. Swap partition size in GiB (`0` = none)
5. Username and hostname

At every prompt, `b` goes back, `r` restarts the choices, and `q` cancels
without changing anything. After `ERASE` it creates a GPT layout, formats and
mounts the partitions, activates swap if chosen, generates the hardware config,
runs `nixos-install`, lets you set the login password, copies the repo to the
new user's home, and cleans up the mounts.

Preview the wizard and summary without touching a disk:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --dry-run
```

The fresh wizard is intended for simple UEFI layouts. Btrfs subvolumes, LUKS,
LVM, RAID, and ZFS still need a manual install. After the first reboot, log in
and run:

```bash
bash ~/nixos-btw/activate.sh
```

### Everyday rebuild

After setup, every change is one command:

```bash
bash ~/nixos-btw/activate.sh
```

It detects this machine, reuses or creates the matching host, and runs
`nixos-rebuild switch`. It refuses to switch a host whose disk UUIDs do not
match the current machine, so building the laptop config on the desktop cannot
reformat or misconfigure anything.

Useful options:

```bash
bash ~/nixos-btw/activate.sh --list        # profiles + hosts + disk match
bash ~/nixos-btw/activate.sh --detect      # show detected CPU/GPU/profile
bash ~/nixos-btw/activate.sh --regenerate  # re-run nixos-generate-config
```

Manual clone alternative:

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh          # existing NixOS, first machine only
bash install.sh --fresh  # from the live ISO
bash activate.sh         # every rebuild after that
```

## Current machines

| Host / config | Hostname | CPU | GPU | Form |
| --- | --- | --- | --- | --- |
| `intel-nvidia` | `nixos-home` | Intel Core i5-12400F | NVIDIA GeForce RTX 4060 (Ada) | Desktop |
| `intel-nvidia-laptop` | `nixos-work` | Intel Core i7-7700HQ | Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal) | Laptop |

The laptop uses PRIME render offload; games render on the dGPU. Details and
tailnet/secret notes are in [docs/hosts.md](docs/hosts.md).

## Desktop

- **Compositors:** Umbriel (Wayland) is the default greeter session; Niri is
  also enabled on both hosts via `my.compositors.niri.enable`. Noctalia
  provides the bar, launcher, notifications, lock screen, and OSD.
- **Settings GUIs:** `umbriel-settings` (`zhafribs/umbriel-settings`) and
  `niri-settings` (`zhafribs/niri-settings`, the C++ Noctalia UI 5.6 Niri
  settings app covering the full Niri 26.04 config schema plus displays and
  KDL lists).
  `Mod+Shift+Z` opens the matching settings window in each session.
- **File manager:** Luciole, themed from Noctalia's palette.
- **Session entry:** `home/apps/umbriel/` and `home/apps/noctalia/`.
- **Niri:** configured in `modules/compositors/niri.nix` and `home/niri/`; its
  keymap mirrors Umbriel where Niri has equivalent actions.

## Repository map

| Path | What it is |
| --- | --- |
| `flake.nix`, `flake.lock` | Inputs, host discovery, Home Manager wiring |
| `activate.sh`, `install.sh` | Machine bootstrap and everyday rebuild |
| `scripts/repo/fresh-install.sh` | Interactive `--fresh` whole-disk wizard (disk, filesystem, EFI, swap, install) |
| `hosts/<name>/` | Per-machine settings, generated profile, disk config |
| `profiles/` | CPU/GPU/form-factor profile definitions |
| `modules/` | NixOS modules grouped by domain (`system/`, `hardware/`, `desktop/`, `gaming/`) |
| `home/` | Home Manager modules and app dotfiles (`home/apps/`) |
| `pkgs/` | Locally packaged or patched applications |
| `scripts/` | Maintenance, system, and user CLI scripts (see `scripts/README.md`) |
| `assets/` | Wallpapers and theme data |
| `docs/` | Architecture, operations, desktop, and reference docs |
| `handoff.md` | Live state for the next session: known issues, pending checks |
| `AGENTS.md`, `CONTRIBUTING.md` | Rules for agent contributors and new developers |

## Documentation

- [Install guide](docs/install.md) — first install or reinstall step by step.
- [Architecture](docs/ARCHITECTURE.md) — module map and import hubs.
- [Where to edit](docs/where-to-edit.md) — task-to-file lookup.
- [Hosts and boot](docs/hosts.md) — profiles, hardware, Limine, tailnet, secrets.
- [Operations](docs/operations.md) — rebuild, update, troubleshooting, migration.
- [Desktop, theming, apps, gaming](docs/desktop.md) — dotfiles, Umbriel/Noctalia, gaming, printing.
- [OpenCode](docs/opencode.md) — skills and maintenance-agent commands.
- [Umbriel keybinds](docs/umbriel-keybinds.md) — keybind formula and current map.
- [RustDesk unattended](docs/rustdesk.md) — DRM/KMS capture, uinput, sudo shim.
- [Printing notes](docs/printing.md) — Brother MFC-J3540DW driver and 600 dpi test.
- [Inspiration](docs/inspiration.md) — reference NixOS, Niri, and Noctalia setups.
- [Contributing](CONTRIBUTING.md) — verification commands and workflow.

## Verification

```bash
nix fmt
nix run nixpkgs#statix -- check .
nix flake check --no-build
nix eval .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full checklist and commit rules.
