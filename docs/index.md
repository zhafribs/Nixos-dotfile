---
title: NixOS flake
---

# NixOS flake — one repo, any CPU/GPU

Portable, per-machine NixOS configuration. A profile describes the CPU, GPU
and form factor; `activate.sh` detects the current machine, writes the matching
host profile, and builds it.

## Install vs rebuild

- **First time on a machine:** `bash install.sh` (or `bash install.sh --fresh`
  from the ISO). It installs the OpenCode skills, then calls `activate.sh`.
- **Every rebuild after that:** `bash activate.sh`. This is the everyday
  command; `install.sh` is not needed again.

Step-by-step in [INSTALL.md](https://github.com/zhafribs/Nixos-dotfile/blob/main/INSTALL.md).
Boot is Limine-only: see the
[Bootloader](https://github.com/zhafribs/Nixos-dotfile#bootloader) section for
what the old firmware entries mean and how they are removed.

- [Repository, install guide and README](https://github.com/zhafribs/Nixos-dotfile)
- [Architecture](ARCHITECTURE.md) — module map and where to add things
- [RustDesk unattended](rustdesk.md) — DRM/KMS capture, uinput, sudo shim, Niri/Umbriel
- [Umbriel keybinds](umbriel-keybinds.md) — formula, current map and free slots
- [Inspiration](INSPIRATION.md) — reference NixOS, Niri and Noctalia setups

## Desktop

Niri and Umbriel are both available from the greeter. Noctalia provides the
bar, launcher, notifications, lock screen and OSD. The repo also carries the
hardware profiles, NVIDIA/PRIME handling, gaming stack, printing, OOM and
OpenCode setup.

## Keybind formula

**Mod looks, Ctrl moves, Alt handles tabs/floats, Shift is the workspace
layer.** The full map is in [Umbriel keybinds](umbriel-keybinds.md).
