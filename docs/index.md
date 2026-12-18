---
title: NixOS flake
---

# NixOS flake — one repo, any CPU/GPU

Portable, per-machine NixOS configuration. A profile describes the CPU, GPU,
and form factor; the installer detects your hardware, creates the matching
host, and enables only what this machine has.

> **New here?** Read the [install guide](install.md) for the full walkthrough.
> Run commands as your normal user, not root.

## Existing NixOS

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

Clones the repo to `~/nixos-btw`, installs Git temporarily through `nix-shell`
if missing, detects CPU/GPU, creates the host, installs OpenCode skills, and
runs `nixos-rebuild switch`.

## Fresh NixOS from the live USB

Boot the NixOS 26.11 ISO in **UEFI mode**, connect to the internet, and run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

> **Warning:** this erases the disk you select. Nothing is written until you
> type `ERASE` at the final summary.

No GParted or manual partitioning/mounting is needed. The wizard asks for the
target disk, root filesystem (`ext4` default, plain `btrfs`, `xfs`, or `f2fs`),
EFI partition size, optional swap size, username, and hostname. Use `b` to go
back, `r` to restart choices, or `q` to cancel safely.

It then creates a GPT layout, formats and mounts the partitions, activates swap
if chosen, generates hardware config, runs `nixos-install`, sets the login
password, copies the repo into the new home, and cleans up mounts.

Preview without changing any disk:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --dry-run
```

Btrfs subvolumes, LUKS, LVM, RAID, and ZFS still need a manual install. After
rebooting into the new system, run `bash ~/nixos-btw/activate.sh`.

## Everyday rebuild

```bash
bash ~/nixos-btw/activate.sh
```

## Guides

- [Install guide](install.md) — existing NixOS and fresh ISO installs, options, troubleshooting
- [Architecture](ARCHITECTURE.md) — module map and where to add things
- [Where to edit](where-to-edit.md) — task-to-file lookup
- [Hosts and boot](hosts.md) — machines, profiles, Limine, tailnet, secrets
- [Operations](operations.md) — rebuild, update, troubleshooting, migration
- [Desktop, theming, apps, gaming](desktop.md) — dotfiles, Umbriel + Noctalia, printing
- [OpenCode](opencode.md) — skills and maintenance-agent commands
- [Umbriel keybinds](umbriel-keybinds.md) — keybind formula and current map
- [RustDesk unattended](rustdesk.md) — DRM/KMS capture, uinput, sudo shim
- [Printing notes](printing.md) — Brother MFC-J3540DW driver and 600 dpi test
- [Inspiration](inspiration.md) — reference NixOS, Niri, and Noctalia setups
- [Contributing](https://github.com/zhafribs/Nixos-dotfile/blob/main/CONTRIBUTING.md) — workflow and verification
