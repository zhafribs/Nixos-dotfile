# Inspiration and reference repos

These are NixOS + Niri + Noctalia setups worth reading. They are **references**,
not dependencies. Each entry lists what to look at and what is worth borrowing
for `~/nixos-btw`.

| Repo | Style | Look at |
| --- | --- | --- |
| [spitfire05/nixos-dotfiles](https://github.com/spitfire05/nixos-dotfiles) | Niri + Noctalia + Stylix, NixOS/WSL/Darwin | `local.nix`, `modules/nixos/cache.nix`, `modules/home/niri.nix`, CI workflows |
| [ctknightdev/nixos](https://github.com/ctknightdev/nixos) | Niri + Noctalia, many inputs | `hosts/terra/disk-*.nix`, `home/niri/{rules,settings,autostart,keybinds}.nix` |
| [triplespike/Spike-dotfiles](https://github.com/triplespike/Spike-dotfiles) | Niri + Noctalia, dynamic themes, VM | `user-config.nix`, `performance.nix`, `home/theme-manager.nix`, `scripts/theme-*` |
| [noctalia-dev/noctalia](https://github.com/noctalia-dev/noctalia) | Upstream shell | `nix/nixos-module.nix`, `nix/home-module.nix`, `docs/user/plugins`, `cachix` branch |
| [lowcache/volnixos](https://github.com/lowcache/volnixos) | Stateless, impermanence, Lix, SOPS, Lanzaboote | `nixos/modules`, `home/shell.nix`, `dots/.memory`, `Makefile`, cache comments |
| [Atemo-C/NixOS-configuration](https://github.com/Atemo-C/NixOS-configuration) | Pure NixOS, no flakes/HM | `computers/<host>/{settings,disko,display}.nix`, `desktop/files/niri/*`, `theming/` |
| [niii-san/nixos-config](https://github.com/niii-san/nixos-config) | Simple flake, Niri + Noctalia | `modules/home/features/*`, `modules/home/deploy-files.nix`, screenshot scripts |
| [milotek/nixeljam](https://github.com/milotek/nixeljam) | Beginner-friendly, flake-parts + import-tree | `docs/EXTENDING.md`, `docs/THEMES.md`, `modules/hosts/computer/*`, `modules/bundles.nix` |
| [SunSinD/NixOS-Config](https://github.com/SunSinD/NixOS-Config) | Portable + VM + secure boot | `modules/nixos/hosts/generic`, `install.sh`, `scripts/finish-install.sh`, `scripts/enable-lanzaboote.sh` |
| [MonkyMars/dotfiles](https://github.com/MonkyMars/dotfiles) | Small `nixos/` + plain dotfiles | `nixos/hosts/void`, `general/niri`, `general/noctalia` |
| [Mohamed-Badry/nixos-dotfiles](https://github.com/Mohamed-Badry/nixos-dotfiles) | Modular Niri + Noctalia | `ARCHITECTURE.md`, `justfile`, `hosts` map in `flake.nix`, `packages/scripts/*` |
| [izhrs/dotfiles](https://github.com/izhrs/dotfiles) | Niri + Noctalia split by app | `home/noctalia/{bar,dock,theme,wallpaper}.nix`, `home/niri/*`, `system/power-management.nix` |
| [MateusAquino/nixconf](https://github.com/MateusAquino/nixconf) | Dendritic, flake-parts + import-tree | `modules/features/*`, `secretspec.toml`, `install/`, `lib/` |

## Ideas worth stealing first

1. **`local.nix` with `git update-index --skip-worktree`** — keep personal
   values (username, email, timezone) in a tracked file with safe defaults, but
   hide the real values from commits. `spitfire05/nixos-dotfiles` does this.
   This repo now has `local.nix` and hosts inherit its defaults.
2. **`justfile`** — short commands like `just switch`, `just update`,
   `just check`. `Mohamed-Badry/nixos-dotfiles` has a good one. This repo has
   scripts; a `justfile` is optional sugar.
3. **`ARCHITECTURE.md`** — a map of what lives where. `Mohamed-Badry` and
   `volnixos` both do this. This repo has `README.md` and `AGENTS.md`; a short
   architecture page would help future agents.
4. **Split Niri and Noctalia configs** — `izhrs/dotfiles` and
   `ctknightdev/nixos` split them into `bar.nix`, `dock.nix`, `theme.nix`,
   `wallpaper.nix`, `rules.nix`, `keybinds.nix`. This repo now renders niri
   from `home/niri/{settings,rules}.nix` and `home/niri/binds/`, so edits are scoped.
5. **A `generic` portable host** — `SunSinD/NixOS-Config` keeps a `generic`
   host that works on any UEFI laptop/desktop. This repo auto-detects hardware,
   but a checked-in `generic` host is a useful fallback.
6. **A VM host** — `Spike-dotfiles` builds a QEMU VM from the same config
   (`user-config.nix` with `gpu = "vm"`). Very useful for testing changes
   without risking the real machine.
7. **Cache comments** — `spitfire05` and `volnixos` explain why `noctalia`
   follows the `cachix` branch and why `niri` does **not** follow nixpkgs.
   This repo pins `noctalia`, `noctalia-greeter`, `umbriel`, and `luciole`
   on their `cachix` branches (no `nixpkgs.follows`) for the same reason.
8. **`docs/EXTENDING.md` / `docs/THEMES.md`** — `nixeljam` documents how to
   extend and re-theme. This repo has `README.md` and `docs/install.md`; a
   customization page is the next obvious doc.
9. **Agent memory** — `volnixos` has `dots/.memory/{decisions,state,todo}.md`.
   This repo now has `AGENTS.md` and a project skill; a `.memory/` folder is a
   natural addition for long-running work.
10. **`nix-index-database` + `comma`** — fast `, package` lookup. Used by
    `nixeljam`, `volnixos`, and `Mohamed-Badry`. Small quality-of-life win.
11. **Limine dual-boot detection** — `MateusAquino/nixconf` appends a Windows
    entry to `/boot/limine/limine.conf` during activation instead of hardcoding
    it. This repo uses the same hook but scans every ESP on every disk, so
    CachyOS or another OS on a second SSD is found too. See
    `scripts/system/detect-boot-entries.py` and
    `boot.loader.limine.extraInstallCommands`.

## Focus and pointer patterns

What the reference repos do for `input` focus:

| Repo | `focus-follows-mouse` | `warp-mouse-to-focus` |
| --- | --- | --- |
| nixeljam | `max-scroll-amount="0%"` | default off |
| volnixos | `max-scroll-amount="0%"` | default off |
| MonkyMars/dotfiles | `max-scroll-amount="0%"` | default off |
| ctknightdev/nixos | enabled | explicit `false` |
| niii-san/nixos-config | enabled | default off |
| Atemo-C/NixOS-configuration | `max-scroll-amount="90%"` | default off |
| MateusAquino/nixconf | `max-scroll-amount="40%"` | `mode="center-xy"` |
| spitfire05/nixos-dotfiles | explicit `false` | explicit `true` |
| Spike-dotfiles / Mohamed-Badry | not set | not set |

The common pattern is **hover focus with a scroll limit and no pointer warp**.
This repo uses:

```kdl
focus-follows-mouse max-scroll-amount="30%"
// warp-mouse-to-focus
```

`30%` lets hovering a partially off-screen window scroll the view up to 30% of
the screen width to focus it; windows further out are ignored. If you want
cursor warping, use `warp-mouse-to-focus mode="center-xy"` instead of plain
`warp-mouse-to-focus`.

## Keybind cheatsheet patterns

| Repo | How it shows the cheatsheet |
| --- | --- |
| volnixos | niri native overlay: `Mod+Slash { show-hotkey-overlay; }` |
| Spike-dotfiles | niri native overlay: `Mod+Shift+Slash { show-hotkey-overlay; }` |
| nixeljam | niri native overlay: `Mod+Shift+Slash { show-hotkey-overlay; }` |
| spitfire05/nixos-dotfiles | niri native overlay via home-manager |
| MonkyMars/dotfiles | native overlay with `hotkey-overlay-title="Show Hotkeys"` |
| Atemo-C/NixOS-configuration | native overlay on `Super+H` |
| MateusAquino/nixconf | `blackbartblues/keymap` Noctalia panel on `F1`, plus per-bind overlay titles |
| Mohamed-Badry/nixos-dotfiles | `kenn/keybind-cheatsheet` Noctalia panel (Niri-only parser) |

This repo uses `kenn/keybind-cheatsheet` for Niri (reads the live
`~/.config/niri/config.kdl` and its includes) and the maintained
`soul/umbriel-keybinds` community Noctalia plugin for Umbriel (reads the live
`~/.config/umbriel/config.toml` and its includes with `scan_includes = true`),
so each session's panel follows its own keymap and Umbriel Settings groups.
Noctalia picks the bar widget from `sessions/${XDG_CURRENT_DESKTOP}.toml`.
The `# Umbriel Config GUI keybind groups:` marker in
`home/apps/umbriel/config.toml` carries the group/order mapping; keep it in
sync with `config.d/keybinds.toml`. The native niri overlay is still available
through `niri msg action show-hotkey-overlay` if you want a no-plugin fallback.

## Bigger features, only if needed

- **`disko`** (nixeljam, ctknightdev, volnixos) — declarative disk layout.
  Powerful, but only worth it once you reinstall often.
- **`lanzaboote` / Secure Boot** (SunSinD, volnixos) — see
  `scripts/enable-lanzaboote.sh` in `SunSinD/NixOS-Config`. Add only if you
  actually want Secure Boot.
- **`sops-nix` / `agenix` / `secretspec`** (volnixos, ctknightdev, nixconf) —
  secrets management. Add when the repo starts holding secrets.
- **`impermanence`** (volnixos, nixeljam) — root on tmpfs. Great, but a large
  behavioural change; do it as a separate project.
- **`nixpak`** (izhrs, nixeljam) — sandboxed applications. Advanced.
- **`declarative-flatpak`** (nixconf) — only if you actually use Flatpaks.

## What not to copy

- **Too many inputs.** Several repos pull 20+ flakes. Each one adds build time
  and breakage. This repo intentionally keeps only the inputs wired in
  `flake.nix` (base system, Noctalia family, local apps).
- **Dendritic/import-tree for a two-machine repo.** Nice for large configs,
  but the current host/profile split is easier to read.
- **Conflicting always-on agent plugins.** This repo uses Ponytail as the only
  always-on plugin; the other collections are skills loaded on demand.
- **Hardcoded hardware UUIDs in shared hosts.** This repo keeps them in
  `hosts/<name>/hardware-configuration.nix` and refuses to switch a host whose
  UUIDs do not match the current disk.
- **A full impermanence/Secure Boot setup before you need it.** Get the daily
  driver stable first.

## Reference setups

[inspiration.md](inspiration.md) lists 13 NixOS/Niri/Noctalia
repos (spitfire05, ctknightdev, triplespike, Noctalia upstream, volnixos,
Atemo-C, niii-san, nixeljam, SunSinD, MonkyMars, Mohamed-Badry, izhrs,
MateusAquino) with the specific ideas worth borrowing and the ones to avoid.
