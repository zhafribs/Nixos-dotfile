# Architecture

The flake is intentionally boring: hosts are thin, shared modules are grouped by
domain, and each directory has a `default.nix` import hub. There is no
`flake-parts`, `import-tree`, or dendritic auto-wiring; explicit imports are
easier to trace and debug for two machines.

## Where things live

| Path | Purpose |
| --- | --- |
| `flake.nix` | Inputs, host auto-discovery, Home Manager wiring |
| `modules/options.nix` | User-facing `my.*` options: username, timezone, keyboard, bootloader, kernel policy |
| `modules/system/` | Machine-independent OS config: kernel, boot, Nix, network, users, locale, services, system packages |
| `modules/hardware/` | Hardware options and conditional GPU/NVIDIA config |
| `modules/desktop/` | Niri, Noctalia, greeter, audio, desktop services, session env, apps, OBS |
| `modules/gaming/` | Steam/Proton/Gamescope and GameMode/MangoHud/vkBasalt |
| `modules/theming.nix` | Stylix palette, fonts, cursor |
| `modules/rustdesk.nix` | RustDesk unattended service ([details](rustdesk.md)) |
| `modules/home.nix` | Home Manager NixOS-module wiring |
| `home/` | Per-user configuration and real app config files |
| `hosts/<name>/` | Machine-specific settings, generated profile and disk config |
| `profiles/` | CPU/GPU/form-factor profiles |
| `scripts/` | Host detection, activation, boot-entry scan, bootloader cleanup, capture tools |
| `docs/` | Reference and architecture notes |
| `mfc-j3540dw.md` | Brother MFC-J3540DW: vendor 300 dpi cap and driverless 600 dpi test |

## Adding something

- **A new OS service or option** → the matching `modules/system/*.nix`.
- **A new hardware branch** → `modules/hardware/` (options in `options.nix`, config in `gpu.nix` or a new file).
- **A desktop app** → `modules/desktop/apps.nix`.
- **A desktop service** (Bluetooth, printing, power) → `modules/desktop/services.nix`.
- **A Niri setting** → `home/niri/settings.nix`; a window rule → `home/niri/rules.nix`.
- **A keybind** → the matching `home/niri/binds/<section>.nix`; the renderer is `home/niri/binds/default.nix`. The Umbriel port lives in `home/apps/umbriel/config.d/` (entry point `home/apps/umbriel/config.toml`); its current map and unbound actions are in `docs/umbriel-keybinds.md`.
- **A Home Manager app config** → `home/files.nix` for symlinks, or a new module imported from `home/default.nix`.
- **A new host** → `bash activate.sh --detect` then `activate.sh --host <name> --profile <profile>`; keep `default.nix` thin.

## Import hubs

- `modules/default.nix` imports the domains.
- `modules/system/default.nix`, `modules/hardware/default.nix`,
  `modules/desktop/default.nix`, and `modules/gaming/default.nix` import their
  files.
- `home/default.nix` imports the per-user concerns.
- `home/niri/default.nix` renders `settings.nix`, `binds/`, and `rules.nix`
  into `~/.config/niri/config.kdl`.

## Verification

After a change:

```bash
nix fmt
nix develop --command statix check .
nix flake check --no-build
nix build --no-link .#nixosConfigurations.intel-nvidia.config.system.build.toplevel
nix build --no-link .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel
```

After Niri changes, also validate the rendered config:

```bash
niri validate -c ~/.config/niri/config.kdl
```

Keep refactors behavior-preserving and in separate commits from feature changes.
