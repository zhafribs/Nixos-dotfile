# Operations and troubleshooting

Everyday commands, updates, troubleshooting, and migration notes.

See also: [Hosts and install](hosts.md) · [Architecture](ARCHITECTURE.md).

## Which script do I run?

Two scripts, two jobs. `install.sh` is for **setting up a machine once**;
`activate.sh` is the **everyday rebuild** after that.

| Situation | Command |
| --- | --- |
| First time on an existing NixOS | one-liner below, or `bash install.sh` after cloning |
| Fresh NixOS from the live ISO | one-liner below with `--fresh` |
| Minimal fresh stage 1 (finish after reboot) | add `--minimal`: `--fresh --minimal` |
| Preview fresh install without changing disks | add `--fresh --dry-run` |
| Any change, `nix flake update`, or normal rebuild | `bash activate.sh` |

`install.sh` is a thin wrapper: on an existing system it clones the repo if
needed, installs the OpenCode skills, and calls `activate.sh`. It is **not** a
second rebuild mechanism, and you do not need it again after setup. From then
on, `activate.sh` alone is enough.

First install on an existing NixOS:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

Fresh install from the NixOS ISO:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

The `--fresh` wizard detects disks and prompts for the target disk, filesystem,
EFI size, optional swap, username, and hostname. It partitions, formats,
mounts, runs `nixos-install`, and cleans up automatically; nothing changes
until `ERASE` is typed at the summary. No GParted or manual mounting is needed.
Add `--dry-run` to preview the prompts and summary safely. Add `--minimal` to
install only the bootable base (`modules/bootstrap.nix`) in the live session,
then reboot and run `bash ~/nixos-btw/activate.sh` to build and switch the full
config on the installed system; the generated host and repo are copied over,
so stage 2 uses the same host and Cachix caches. Before partitioning,
the wizard holds an installer lock and rechecks the selected disk's stable
identity, size, mounted descendants, and `/mnt`. See the
[install guide](install.md#b-fresh-install-from-the-nixos-iso) for details,
including the simple UEFI layouts supported by the wizard.

### Everyday rebuild

Fish shell commands from `home/cli.nix`:

| Command | What it does |
| --- | --- |
| `rebuild` | Rebuild and switch this machine through `activate.sh` |
| `update` | Update pinned PhoneBox/MailCraft packages and flake inputs, then rebuild |
| `pull` | Run `git status`, `git pull --ff-only`, then rebuild |
| `push` | Commit all repo changes with `scripts/repo/git-sync.sh` and push |
| `fix [prompt]` | Maintenance agent: prompt, else `last-failure.log`, else repo verification; does not switch or push |
| `clean` | `nh clean all --keep-since 7d --keep 3` |

`rebuild`, `update`, `pull`, and `push` write to
`~/.cache/nixos-btw/last.log`; a failed run is copied to `last-failure.log`.
Shell aliases: `cat` → `bat`, `top` → `btop`.

The underlying rebuild command works outside fish too:

```bash
bash ~/nixos-btw/activate.sh
```

It detects this machine, reuses (or creates) the matching host, and runs
`nixos-rebuild switch`. The config name is the host directory, e.g.
`intel-nvidia`.

Useful options:

```bash
bash ~/nixos-btw/activate.sh --list        # profiles + hosts + disk match
bash ~/nixos-btw/activate.sh --detect      # show detected CPU/GPU/profile
bash ~/nixos-btw/activate.sh intel-nvidia  # force a profile
bash ~/nixos-btw/activate.sh --regenerate  # re-run nixos-generate-config
bash ~/nixos-btw/activate.sh --host pc2 --profile amd-amd
```

`activate.sh` refuses to switch a host whose disk UUIDs do not match the
current machine (unless `--force` is passed), so accidentally building the
laptop config on the desktop cannot reformat or misconfigure anything.

## Update

```bash
update
```

That updates the pinned PhoneBox agent and MailCraft packages when needed,
refreshes the flake inputs, and rebuilds. The manual equivalent is:

```bash
bash ~/nixos-btw/scripts/repo/update-phonebox.sh
bash ~/nixos-btw/scripts/repo/update-mailcraft.sh
nix flake update --flake ~/nixos-btw
bash ~/nixos-btw/activate.sh
```

PhoneBox's pages, shortcuts and display settings are shared through the repo
(`home/apps/phonebox/`). `activate.sh` applies them to each machine's
`~/.config/PhoneBox/config.json`; pairing, LAN, Discord credentials and other
secrets stay machine-local. If you pair the phone after a rebuild, apply them once with:

```bash
python3 ~/nixos-btw/scripts/system/phonebox-sync
```

## Offline filesystem check

After hard power-offs or filesystem warnings, force a full offline repair from
the running system:

```bash
fsck-offline
```

It asks for sudo once, loads the running kernel with
`fsck.mode=force fsck.repair=yes` via kexec, and reboots after a 5-second
cancel window (Ctrl+C). The initrd and boot then check and auto-repair local
filesystems before mounting them. No boot menu selection or post-boot cleanup
is needed; the next normal reboot uses the usual Limine entry.

## Troubleshooting

- **Wrong profile detected**: run `activate.sh --detect`; pass a profile
  explicitly (`activate.sh amd-nvidia-laptop`) or set `NVIDIA_GENERATION=...`.
- **“host belongs to a different disk”**: you are probably using a host created
  for another machine. Run without arguments to auto-create a suffixed host, use
  `--host <new-name>`, or `--force` if you really mean it.
- **Black screen after switching to NVIDIA**: pick the previous generation in
  the Limine menu; check `journalctl -b -1 -u display-manager`.
- **Steam uses the iGPU**: confirm `hardware.nvidia.prime.offload.enable` is
  true in the host (`nix eval .#nixosConfigurations.<host>.config.hardware.nvidia.prime.offload.enable`),
  or prefix the game with `nvidia-offload %command%`.
- **Existing app config replaced by a symlink**: the original was kept as
  `~/.config/<app>.hm-backup`.
- **Wrong NVIDIA driver branch**: set `my.hardware.nvidia.generation` in
  `hosts/<name>/default.nix`, or override `hardware.nvidia.open` /
  `hardware.nvidia.package`.
- **`dbus-broker` “Ignoring duplicate name …” lines**: the repo uses the
  default `dbus-broker`. Those lines are harmless; classic `dbus-daemon`
  hid them but required a reboot when switching an existing broker install.
- **CUPS `Unable to change ownership … Bad file descriptor`**: CUPS 2.4.20 on
  NixOS symlinked configs; the repo runs `cupsd` against `/var/lib/cups` with
  regular copies of `cupsd.conf` and `cups-files.conf`. If it returns, check
  those copies and the CUPS preStart script.
- **`gkr-pam: unable to locate daemon control file`**: harmless; the next
  lines show the stashed password and `gnome-keyring-daemon … unlocked keyring`.
  If the keyring prompts every boot, its password differs from the login
  password; change it in Seahorse or recreate `login.keyring`.
- **Avahi “another mDNS stack”**: laptop disables systemd-resolved mDNS
  (`services.resolved.settings.Resolve.MulticastDNS = false`); Avahi remains.
  The desktop still runs both.
- **The machine still boots the old menu**: you picked `Linux Boot Manager` or
  `UEFI OS` in the firmware menu, or the cleanup has not run yet. Run
  `sudo bash ~/nixos-btw/scripts/system/clean-bootloaders.sh` (dry run), then
  `--apply`, or run `bash activate.sh` and reboot. After that the NixOS ESP's
  old entries are gone; firmware entries belonging to other disks are preserved.
- **`systemd-logind … Version string … is not a valid version`**: stale
  systemd-boot entries. The boot cleanup removes systemd-boot and those entries;
  until the next rebuild the warnings are harmless.
- **ACPI/TPM, NVIDIA taint, CPU vulnerability lines**: firmware/hardware.
  ACPI/TPM is HP BIOS F.24; the laptop GTX 1050 is Pascal and must use the
  proprietary driver (`open = false`), so the taint is expected. The desktop
  RTX 4060 uses the open modules and does not taint. These are not failures.
## Migration note

The old host names were renamed to profile names:

| Old | New |
| --- | --- |
| `omen` | `intel-nvidia-laptop` |
| `msi-home` | `intel-nvidia` |

`activate.sh` still accepts `omen` and `msi-home` as aliases. Direct
`nixos-rebuild --flake .#omen` calls should use the new names (and `path:` if
the host files are not committed yet):

```bash
sudo nixos-rebuild switch --flake "path:$HOME/nixos-btw#intel-nvidia-laptop"
```
