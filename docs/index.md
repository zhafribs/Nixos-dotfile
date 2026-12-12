---
title: NixOS flake
---

# NixOS flake — one repo, any CPU/GPU

Portable, per-machine NixOS configuration. A profile describes the CPU, GPU
and form factor; `activate.sh` detects the current machine, writes the matching
host profile, and builds it.

- [Repository, install guide and README](https://github.com/zhafribs/Nixos-dotfile)
- [Architecture](ARCHITECTURE.md) — module map and where to add things
- [RustDesk unattended](rustdesk.md) — DRM/KMS capture, uinput, sudo shim, Niri/Umbriel
- [OBS CUDA cache](obs-cuda-cache.md) — save, publish, check and fetch the custom ONNX Runtime cache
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
