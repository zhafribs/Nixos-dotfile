# NixOS flake — one repo, any CPU/GPU

[![check](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml/badge.svg)](https://github.com/zhafribs/Nixos-dotfile/actions/workflows/check.yml)
[Documentation](https://zhafribs.github.io/Nixos-dotfile/)

Portable, per-machine NixOS configuration. A profile describes the CPU, GPU,
and form factor; `activate.sh` detects this machine, writes the matching host,
and builds only what is present.

> This folder (`~/nixos-btw`) is the single source of truth. `/etc/nixos` is
> not used.

**Contents:** [Existing NixOS](#existing-nixos) · [Fresh NixOS from the live USB](#fresh-nixos-from-the-live-usb) · [Everyday rebuild](#everyday-rebuild) · [Machines and desktop](#machines-and-desktop) · [Repository map](#repository-map) · [Documentation](#documentation) · [Verification](#verification)

## Existing NixOS

<details markdown="1">
<summary>Show the one-line install</summary>

Run as your normal user, not root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

Clones the repo to `~/nixos-btw` (or `NIXOS_DOTFILES_DIR`), temporarily provides
Git through `nix-shell` if missing, detects CPU/GPU, creates the host directory,
installs the OpenCode skills, and runs `nixos-rebuild switch`.

Manual clone alternative:

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh
```

</details>

## Fresh NixOS from the live USB

<details markdown="1">
<summary>Show the fresh-install wizard</summary>

> **Warning:** this erases the disk you select. Nothing is written until you
> type `ERASE` at the final summary.

Boot the NixOS 26.11 ISO in **UEFI mode**, connect to the internet, and run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

The wizard asks for:

1. Target disk (model, serial, size shown; live media excluded)
2. Root filesystem: `ext4` (default), plain `btrfs`, `xfs`, or `f2fs`
3. EFI partition size in MiB
4. Swap partition size in GiB (`0` = none)
5. Username and hostname

At every prompt, `b` goes back, `r` restarts, and `q` cancels safely. After
confirmation it creates GPT partitions, formats and mounts them, activates
swap if chosen, generates hardware config, runs `nixos-install`, sets the login
password, copies the repo into the new home, and cleans up mounts.

No GParted or manual partitioning/mounting is needed. Preview without touching
a disk:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --dry-run
```

Btrfs subvolumes, LUKS, LVM, RAID, and ZFS still need a manual install. After
the first reboot, log in and run `bash ~/nixos-btw/activate.sh`.

</details>

## Everyday rebuild

<details markdown="1">
<summary>Show fish commands, rebuild options, and logging</summary>

Fish shell commands from `home/cli.nix`:

| Command | What it does |
| --- | --- |
| `rebuild` | Rebuild and switch this machine using `activate.sh` |
| `update` | Update pinned PhoneBox/MailCraft packages and flake inputs, then rebuild |
| `pull` | `git status`, `git pull --ff-only`, then rebuild |
| `push` | Commit all repo changes with `git-sync.sh` and push |
| `fix [prompt]` | Maintenance agent: uses prompt, else `last-failure.log`, else repo verification; never switches or pushes |
| `clean` | `nh clean all --keep-since 7d --keep 3` |

`rebuild`, `update`, `pull`, and `push` log to `~/.cache/nixos-btw/last.log`;
a failed run is copied to `last-failure.log`. Shell aliases: `cat` → `bat`,
`top` → `btop`.

The underlying command works outside fish too:

```bash
bash ~/nixos-btw/activate.sh
```

It detects this machine, reuses or creates the matching host, and runs
`nixos-rebuild switch`. It refuses to switch a host whose disk UUIDs do not
match the current machine.

```bash
bash ~/nixos-btw/activate.sh --list        # profiles + hosts + disk match
bash ~/nixos-btw/activate.sh --detect      # show detected CPU/GPU/profile
bash ~/nixos-btw/activate.sh --regenerate  # re-run nixos-generate-config
```

</details>

## Machines and desktop

<details markdown="1">
<summary>Show current machines and desktop stack</summary>

| Host / config | Hostname | CPU | GPU | Form |
| --- | --- | --- | --- | --- |
| `intel-nvidia` | `nixos-home` | Intel Core i5-12400F | NVIDIA GeForce RTX 4060 (Ada) | Desktop |
| `intel-nvidia-laptop` | `nixos-work` | Intel Core i7-7700HQ | Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal) | Laptop |

The laptop uses PRIME render offload; games render on the dGPU. Details and
tailnet/secret notes are in [docs/hosts.md](docs/hosts.md).

- **Compositors:** Umbriel is the default greeter session; Niri is also
  enabled. Noctalia provides the bar, launcher, notifications, lock screen, and
  OSD.
- **Settings GUIs:** `umbriel-settings` and `niri-settings` (Noctalia UI 5.6).
  `Mod+Shift+Z` opens the matching settings window.
- **File manager:** Luciole, themed from Noctalia's palette.
- **Session config:** `home/apps/umbriel/`, `home/apps/noctalia/`, and
  `modules/compositors/niri.nix` plus `home/niri/`.

</details>

## Repository map

<details markdown="1">
<summary>Show repository layout</summary>

| Path | What it is |
| --- | --- |
| `flake.nix`, `flake.lock` | Inputs, host discovery, Home Manager wiring |
| `activate.sh`, `install.sh` | Machine bootstrap and everyday rebuild |
| `scripts/repo/fresh-install.sh` | Interactive `--fresh` whole-disk wizard |
| `hosts/<name>/` | Per-machine settings, generated profile, disk config |
| `profiles/` | CPU/GPU/form-factor profile definitions |
| `modules/` | NixOS modules grouped by domain |
| `home/` | Home Manager modules and app dotfiles (`home/apps/`) |
| `pkgs/` | Locally packaged or patched applications |
| `scripts/` | Maintenance, system, and user CLI scripts |
| `assets/` | Wallpapers and theme data |
| `docs/` | Guides and reference docs |
| `handoff.md` | Live state for the next session |
| `AGENTS.md`, `CONTRIBUTING.md` | Rules for agent contributors |

</details>

## Documentation

<details markdown="1">
<summary>Show documentation links</summary>

- [Install guide](docs/install.md) — first install, fresh ISO, troubleshooting
- [Architecture](docs/ARCHITECTURE.md) — module map and import hubs
- [Where to edit](docs/where-to-edit.md) — task-to-file lookup
- [Hosts and boot](docs/hosts.md) — profiles, Limine, tailnet, secrets
- [Operations](docs/operations.md) — rebuild, update, troubleshooting
- [Desktop, theming, apps, gaming](docs/desktop.md) — dotfiles, Umbriel, Noctalia
- [OpenCode](docs/opencode.md) — skills and maintenance-agent commands
- [Umbriel keybinds](docs/umbriel-keybinds.md) — keybind formula and map
- [RustDesk](docs/rustdesk.md) — DRM/KMS capture, uinput, sudo shim
- [Printing](docs/printing.md) — Brother MFC-J3540DW notes
- [Inspiration](docs/inspiration.md) — reference NixOS, Niri, Noctalia setups
- [Contributing](CONTRIBUTING.md) — verification and workflow

</details>

## Verification

<details markdown="1">
<summary>Show verification commands</summary>

```bash
nix fmt
nix run nixpkgs#statix -- check .
nix flake check --no-build
nix eval .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full checklist and commit rules.

</details>
