---
title: NixOS flake
---

# NixOS flake — one repo, any CPU/GPU

Portable, per-machine NixOS configuration. Hardware detection creates the
matching host automatically, so only what this machine has is enabled.

**Contents:** [Existing NixOS](#existing-nixos) · [Fresh NixOS from the live USB](#fresh-nixos-from-the-live-usb) · [Preview safely](#preview-safely) · [Requirements and limits](#requirements-and-limits) · [Everyday rebuild](#everyday-rebuild) · [Documentation](#documentation)

## Existing NixOS

<details markdown="1">
<summary>Show the one-line install</summary>

Run as your normal user, not root:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

Clones the repo to `~/nixos-btw`, temporarily provides
Git through `nix-shell` if missing, detects CPU/GPU, creates the host, installs
OpenCode skills, and runs `nixos-rebuild switch`.

</details>

## Fresh NixOS from the live USB

<details markdown="1">
<summary>Show the fresh-install wizard</summary>

> **Warning:** this erases the disk you select. Nothing is written until you
> type `ERASE` at the final summary.

Boot the NixOS 26.11 ISO in **UEFI mode**, connect to the internet, then run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

The wizard asks for the target disk, root filesystem (`ext4` default, plain
`btrfs`, `xfs`, or `f2fs`), EFI size, optional swap size, username, and
hostname. Use `b` to go back, `r` to restart, or `q` to cancel safely.

After `ERASE`, it partitions GPT, formats and mounts, activates swap if chosen,
generates hardware config, runs `nixos-install`, sets the login password,
copies the repo into the new home, and cleans up mounts. Reboot, log in, then
run `bash ~/nixos-btw/activate.sh`.

Add `--minimal` to install only a small bootable base (same Limine/Secure Boot
setup, user, NetworkManager, `git`, `curl`) and build the full config on the
installed system after reboot:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --minimal
```

No GParted or manual mounts are needed.

</details>

## Preview safely

<details markdown="1">
<summary>Show the dry-run command</summary>

Runs the wizard prompts and summary without changing any disk:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --dry-run
```

</details>

## Requirements and limits

<details markdown="1">
<summary>Show requirements and supported layouts</summary>

- UEFI boot and internet are required.
- Simple layout: one EFI system partition, optional swap, one root partition.
- Btrfs subvolumes, LUKS, LVM, RAID, and ZFS need a manual install.
- Full steps and troubleshooting: [install guide](install.md).

</details>

## Everyday rebuild

<details markdown="1">
<summary>Show fish commands, rebuild options, and logging</summary>

Fish shell commands from `home/cli.nix`:

| Command | What it does |
| --- | --- |
| `rebuild` | Rebuild and switch this machine |
| `update` | Update PhoneBox/MailCraft pins and flake inputs, then rebuild |
| `pull` | Fast-forward pull, then rebuild |
| `push` | Commit all repo changes and push |
| `fix [prompt]` | Maintenance agent using prompt, last failure log, or repo verification |
| `clean` | `nh clean all --keep-since 7d --keep 3` |

`rebuild`, `update`, `pull`, and `push` log to
`~/.cache/nixos-btw/last.log`; failures are copied to `last-failure.log`.
Aliases: `cat` → `bat`, `top` → `btop`.

Outside fish:

```bash
bash ~/nixos-btw/activate.sh
```

It detects this machine, reuses or creates its host, and runs
`nixos-rebuild switch`.

</details>

## Documentation

<details markdown="1">
<summary>Show guide links</summary>

[Install guide](install.md) · [Architecture](ARCHITECTURE.md) · [Where to edit](where-to-edit.md) · [Hosts and boot](hosts.md) · [Operations](operations.md) · [RAM and BIOS stability](ram-bios-stability.md) · [Hard-lockup investigation](hard-lockup.md) · [Desktop](desktop.md) · [OpenCode](opencode.md) · [Umbriel keybinds](umbriel-keybinds.md) · [RustDesk](rustdesk.md) · [Printing](printing.md) · [Inspiration](inspiration.md) · [Contributing](https://github.com/zhafribs/Nixos-dotfile/blob/main/CONTRIBUTING.md)

</details>

<script>
  (function () {
    function openTarget() {
      var id = decodeURIComponent(location.hash.slice(1));
      var target = id && document.getElementById(id);
      if (!target) return;
      var details = target.tagName === "DETAILS" ? target : target.nextElementSibling;
      if (details && details.tagName === "DETAILS") details.open = true;
    }
    document.addEventListener("DOMContentLoaded", openTarget);
    window.addEventListener("hashchange", openTarget);
  })();
</script>
