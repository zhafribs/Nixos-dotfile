# Architecture

The flake is intentionally boring: hosts are thin, shared modules are grouped by
domain, and each directory has a `default.nix` import hub. There is no
`flake-parts`, `import-tree`, or dendritic auto-wiring; explicit imports are
easier to trace and debug for two machines.

## Where things live

| Path | Purpose |
| --- | --- |
| `flake.nix`, `flake.lock` | Inputs, host auto-discovery, Home Manager wiring |
| `activate.sh`, `install.sh` | Machine bootstrap and everyday rebuild |
| `scripts/repo/fresh-install.sh` | Interactive `--fresh` UEFI whole-disk wizard |
| `local.nix` | Shared user identity: username, timezone, keyboard, git name/email |
| `modules/options.nix` | User-facing `my.*` options: username, timezone, keyboard, bootloader, kernel policy |
| `modules/system/` | Machine-independent OS config: kernel, boot, Nix, network, users, locale, services, system packages |
| `modules/hardware/` | Hardware options and conditional GPU/NVIDIA config |
| `modules/desktop/` | Niri, Noctalia, greeter, audio, desktop services, session env, apps, OBS, RustDesk |
| `modules/gaming/` | Steam/Proton/Gamescope and GameMode/MangoHud/vkBasalt |
| `modules/theming.nix` | Stylix palette, fonts, cursor |
| `modules/home.nix` | Home Manager NixOS-module wiring |
| `home/` | Per-user configuration and real app config files (symlinked from `home/apps/`) |
| `hosts/<name>/` | Machine-specific settings, generated profile and disk config |
| `profiles/` | CPU/GPU/form-factor profiles |
| `pkgs/` | Locally packaged or patched applications ([index](../pkgs/README.md)) |
| `scripts/` | Repo maintenance, system, desktop CLI, and data files ([index](../scripts/README.md)) |
| `assets/` | Wallpapers and theme assets |
| `docs/` | Guides; entry point [index.md](index.md), task lookup [where-to-edit.md](where-to-edit.md) |
| `handoff.md` | Live state for the next session: known issues, pending checks |

## Import hubs

- `modules/default.nix` imports the domains.
- `modules/system/default.nix`, `modules/hardware/default.nix`,
  `modules/desktop/default.nix`, and `modules/gaming/default.nix` import their
  files.
- `home/default.nix` imports the per-user concerns.
- `home/niri/default.nix` renders `settings.nix`, `binds/`, and `rules.nix`
  into `~/.config/niri/config.kdl`.

## Runtime config flow

- `home/files.nix` symlinks repo files/directories into `~/.config` and
  `~/.local/share` (for example `home/apps/kitty`, `home/apps/noctalia`,
  `home/apps/umbriel`, `assets/wallpapers`).
- Noctalia resolves the wallpaper palette and renders its built-in templates
  (kitty, btop, GTK, Qt, niri, umbriel, luciole) plus the `umbriel_settings`
  user template into `~/.config/umbriel/noctalia-palette.json`.
- GUI-written state lives in tracked files (for example
  `home/apps/noctalia/state/settings.toml`, `home/apps/mimeapps.list`,
  `home/apps/umbriel/config.d/outputs.toml`); treat those as state rather than
  hand-edited config.

## Adding something

- **A new OS service or option** → the matching `modules/system/*.nix`.
- **A new hardware branch** → `modules/hardware/` (options in `options.nix`, config in `gpu.nix` or a new file).
- **A desktop app** → `modules/desktop/apps.nix`.
- **A desktop service** (Bluetooth, printing, power) → `modules/desktop/services.nix`.
- **A local package** → `pkgs/<name>/default.nix` and add it to `pkgs/README.md`.
- **A Niri setting** → `home/niri/settings.nix`; a window rule → `home/niri/rules.nix`.
- **A keybind** → the matching `home/niri/binds/<section>.nix`; the renderer is `home/niri/binds/default.nix`. The Umbriel port lives in `home/apps/umbriel/config.d/` (entry point `home/apps/umbriel/config.toml`); its current map and unbound actions are in `docs/umbriel-keybinds.md`.
- **A Home Manager app config** → `home/files.nix` for symlinks, or a new module imported from `home/default.nix`.
- **A script** → `scripts/repo/`, `scripts/system/`, or `scripts/desktop/`; register user commands in `home/cli.nix`.
- **A new host** → `bash scripts/repo/new-host.sh`; keep `hosts/<name>/default.nix` thin.

## Verification

After a change:

```bash
bash tests/run.sh
nix fmt
nix run nixpkgs#statix -- check .
nix flake check --no-build
nix build --no-link .#nixosConfigurations.intel-nvidia.config.system.build.toplevel
nix build --no-link .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel
```

After Niri changes, also validate the rendered config:

```bash
niri validate -c ~/.config/niri/config.kdl
```

Keep refactors behavior-preserving and in separate commits from feature changes.
