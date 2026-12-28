# Where to edit

Find the file for a task. If your task is not here, check
[Architecture](ARCHITECTURE.md) or `handoff.md`.

## Machine and boot

| Task | File |
| --- | --- |
| Username, timezone, keyboard, git identity | `local.nix` |
| Per-host hostname and extra modules | `hosts/<name>/default.nix` |
| Disk layout / UUIDs | `hosts/<name>/hardware-configuration.nix` (do not regenerate blindly) |
| CPU/GPU profile selection | `hosts/<name>/profile.nix` → `profiles/` |
| Generic NixOS options | `modules/system/` |
| Kernel policy (normal/old) | `modules/system/kernel.nix`, `modules/hardware/` |
| Bootloader, Limine cleanup, boot entries | `modules/system/boot.nix`, `scripts/system/clean-bootloaders.sh`, `scripts/system/detect-boot-entries.py` |
| Hardware detection / profiles | `scripts/system/detect-hardware.sh`, `profiles/` |
| New host scaffolding | `scripts/repo/new-host.sh` |

## Desktop and session

| Task | File |
| --- | --- |
| Umbriel compositor config | `home/apps/umbriel/config.toml`, `home/apps/umbriel/config.d/` |
| Umbriel keybinds | `home/apps/umbriel/config.d/keybinds.toml` (map: `docs/umbriel-keybinds.md`) |
| Umbriel Settings overrides | `home/apps/umbriel/umbriel-settings.toml` |
| Per-machine display overrides | `home/apps/umbriel/config.d/outputs.local.toml` (local state; tracked default is `outputs.toml`) |
| Noctalia config and theme templates | `home/apps/noctalia/config.toml` |
| Noctalia palette template for Umbriel Settings | `home/apps/noctalia/umbriel-settings-palette.json` |
| Noctalia GUI state (enabled plugins/widgets) | `home/apps/noctalia/state/settings.toml` (GUI-written) |
| Wallpaper and sync | `assets/wallpapers/`, `scripts/system/sync-wallpaper.sh` |
| Gtk settings | `home/apps/gtk-3.0/`, `home/apps/gtk-4.0/` |
| Qt theme settings | `home/apps/qt6ct/`, `home/config/kdeglobals` |
| Icon/cursor theme pins | `home/dconf.nix`, `home/apps/xsettingsd/xsettingsd.conf` |
| Fastfetch layout | `home/apps/fastfetch/config.jsonc` |
| Niri config | `home/niri/` (generated), `home/apps/niri/` (live additions), `modules/compositors/niri.nix` |
| App config symlinks | `home/files.nix` |
| CLI wrappers and shell commands (`rebuild`, `update`, `push`, …) | `home/cli.nix` |
| Default applications | `home/apps/mimeapps.list` (GUI-writable) |

## Applications and packages

| Task | File |
| --- | --- |
| Install an app | `modules/desktop/apps.nix` or a focused `modules/desktop/*.nix` |
| Locally patched/package apps | `pkgs/<name>/default.nix` (index: `pkgs/README.md`) |
| Desktop entries | `home/desktop-entries.nix` |
| Flatpak apps | `scripts/data/flatpak-apps.txt`, `scripts/system/flatpak-sync` |
| Printing / Brother queue | `hosts/intel-nvidia-laptop/printing.nix`, `pkgs/cups-brother-mfcj3540dw/` |
| RustDesk unattended | `modules/desktop/rustdesk.nix` (notes: `docs/rustdesk.md`) |
| Gaming stack | `modules/gaming/` |
| OpenCode config/skills | `home/opencode.nix`, `scripts/repo/opencode-skills.json` |

## Repository maintenance

| Task | File |
| --- | --- |
| Build/rebuild | `activate.sh` (logic in `scripts/lib.sh`) |
| Update pinned inputs, PhoneBox, MailCraft | `scripts/repo/update-*.sh`; shell command `update` in `home/cli.nix` |
| Commit and push everything | `scripts/repo/git-sync.sh`; shell command `push` |
| Verification | `CONTRIBUTING.md`, `.github/workflows/check.yml` |
| Live state / known issues | `handoff.md` |
| Hard-lockup investigation / BERT evidence | `docs/hard-lockup.md`, `~/repair-evidence-20261227/` |

## Conventions

- `home/apps/<app>/` directories are usually symlinked into `~/.config/<app>`;
  edit them in the repo, no rebuild required for app config changes.
- Mutable GUI-written files are called out above; treat them as state, not
  hand-written config.
- Keep hardware variation in `profiles/` and `modules/hardware/`, not in desktop
  modules.
- New scripts go in `scripts/system/`, `scripts/repo/`, or `scripts/desktop/`
  with a short header comment; register user-facing commands in `home/cli.nix`.
