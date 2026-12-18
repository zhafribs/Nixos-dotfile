# Install this NixOS config

Two ways to install. Pick the one that matches you.

- **A. You already run NixOS** → [existing NixOS](#a-existing-nixos)
- **B. You are installing NixOS from scratch** → [fresh install](#b-fresh-install-from-the-nixos-iso)

The scripts detect your CPU/GPU, create the right host, install the OpenCode
skills, and rebuild. You do not need to edit Nix files first.

**`install.sh` sets a machine up once. `activate.sh` is every rebuild after
that.** `install.sh` only installs the OpenCode skills and then calls
`activate.sh`; it is not a second rebuild path, and you do not need it again.

---

## A. Existing NixOS

Open a terminal as your normal user and run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh)
```

This clones the repo to `~/nixos-btw` (using `nix-shell -p git` if `git` is
missing), then runs the installer below. Set `NIXOS_DOTFILES_DIR=/path` to
clone somewhere else.

Or clone manually first:

```bash
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh
```

Your current username and hostname are reused. Edit `local.nix` if your
timezone or Git identity differs from the defaults.

What happens:

1. The OpenCode skill collection is installed into `~/.config/opencode`.
2. Your CPU/GPU is detected.
3. `hosts/<your-profile>/` is created if it does not exist, using your current
   username and hostname.
4. `nixos-rebuild switch` applies the config.

If the kernel or GPU driver changed, reboot:

```bash
sudo reboot
```

If `~/nixos-btw` already exists, skip the first command.

> **Private repo?** GitHub will ask for a username and password. Use your
> GitHub username and a **personal access token** as the password. A normal
> GitHub password does not work.
>
> Or use browser login instead. Run these once per machine, then clone
> normally:
>
> ```bash
> nix-shell -p gh
> gh auth login --web
> gh auth setup-git
> ```
>
> Approve the one-time code in the browser. Git now uses that login.

---

## B. Fresh install from the NixOS ISO

The `--fresh` installer is an interactive whole-disk wizard. It detects disks,
asks what to do, and performs partitioning, formatting, swapping, mounting, and
`nixos-install` itself. **It erases the disk you select**, so back up first.

It supports simple UEFI layouts: EFI system partition, optional swap partition,
and one root partition formatted as `ext4`, plain `btrfs`, `xfs`, or `f2fs`.
Advanced layouts such as btrfs subvolumes, LUKS, LVM, RAID, or ZFS still need
manual installation.

### 1. Make the USB

1. Download the **NixOS 26.11 ISO** from <https://nixos.org/download>.
2. Write it to a USB stick with Balena Etcher, Rufus, or `dd`.
3. Boot the USB in **UEFI mode**.

### 2. Connect to the internet

On the live desktop, open a terminal and run `nmtui` if Wi-Fi is needed, or use
a wired connection. The installer also checks connectivity and offers to open
`nmtui` if offline.

### 3. Run the installer

On the live desktop, open a terminal as the normal live user and run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

The one-liner clones the repo into the live environment and starts the wizard.
At every prompt you can type:

- `b` to go back one step
- `r` to restart the choices
- `q` to cancel without changing anything

The wizard asks for:

1. Target disk (model, serial, size shown; live boot media excluded)
2. Root filesystem: `ext4` default, plain `btrfs`, `xfs`, or `f2fs`
3. EFI partition size in MiB
4. Swap partition size in GiB (`0` = none)
5. Username
6. Hostname

It then shows a summary and **does not touch the disk until you type `ERASE`**.
After confirmation it creates a GPT layout, formats and mounts the partitions,
activates swap if chosen, generates hardware configuration, runs
`nixos-install`, asks you to set the login password, copies the repo to the new
user’s home, and cleans up the mounts.

To inspect the prompts and summary without modifying any disk:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh --dry-run
```

If you prefer to clone manually first:

```bash
nix-shell -p git
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh --fresh
```

The hostname is stored in `hosts/<name>/default.nix`; it is not taken from
`local.nix`. Edit `local.nix` after installing if your Git identity or other
personal defaults differ.

### 4. Reboot

```bash
sudo reboot
```

Remove the USB when the screen goes black. Log in as the user you chose.

### 5. Finish

Open a terminal and run the everyday command from now on:

```bash
bash ~/nixos-btw/activate.sh
```

On this first run it also installs the OpenCode skills and applies the config.
Reboot once more if the kernel or GPU driver changed. After this, use
`activate.sh` for every change; you do not need `install.sh` again.

---

## What the scripts do

| Script | When to run it | What it does |
| --- | --- | --- |
| `install.sh` | **once**, on an existing NixOS | Installs the OpenCode skills, then calls `activate.sh`. |
| `install.sh --fresh` | **once**, from the live ISO | Interactive disk/filesystem/swap/usernames prompts; partitions GPT, formats, mounts, generates hardware config, runs `nixos-install`, sets the password, copies the repo. Nothing changes before `ERASE`. |
| `install.sh --fresh --dry-run` | to preview | Runs the prompts and summary without touching any disk. |
| `activate.sh` | **every rebuild** after setup | Detects hardware, creates/reuses `hosts/<profile>`, runs `nixos-rebuild switch`. |
| `scripts/system/clean-bootloaders.sh` | automatically from Limine's install hook | Removes GRUB/systemd-boot so Limine is the only bootloader. See [Bootloader](hosts.md#bootloader). |
| `scripts/repo/opencode-skills.sh` | rarely, to update skills | Installs/updates the OpenCode skills and Ponytail. |
| `scripts/system/detect-hardware.sh` | for checking detection | Shows what CPU/GPU/profile was detected. |

The call chain is `install.sh` → `activate.sh` → `nixos-rebuild switch`. Only
the last two matter once the machine is installed.

---

## Common problems

**`git: command not found`**

The one-line bootstrap supplies Git through `nix-shell -p git` when needed. If
you are cloning manually, run `nix-shell -p git` first.

**GitHub asks for a password and rejects it**

Create a personal access token: GitHub → Settings → Developer settings →
Personal access tokens. Use the token as the password.

**`this installer needs the live ISO booted in UEFI mode`**

Reboot the USB and choose its UEFI boot entry.

**`/mnt is already a mountpoint`**

Unmount the old target before rerunning the wizard, for example
`sudo umount -R /mnt`.

**A target disk is rejected for mounted partitions**

Unmount those partitions first, or select another disk. Never select the live
USB or a disk whose data you want to keep.

**The script says not to run as root**

Run it as your normal user:

```bash
bash ~/nixos-btw/install.sh
```

The script calls `sudo` itself when it needs it.

**Wrong CPU/GPU detected**

```bash
bash ~/nixos-btw/scripts/system/detect-hardware.sh --human
```

Force the NVIDIA generation if needed:

```bash
NVIDIA_GENERATION=pascal bash ~/nixos-btw/activate.sh
```

**Black screen after reboot**

In the Limine menu, pick the previous generation. Then check:

```bash
journalctl -b -1 -u display-manager
```

**Update later**

```bash
nix flake update --flake ~/nixos-btw
bash ~/nixos-btw/activate.sh
```

---

## If you use OpenCode on this machine

The repo requires its skill collection. Before changing the repo, another
OpenCode session runs:

```bash
bash ~/nixos-btw/scripts/repo/opencode-skills.sh --check
```

If that fails, it installs the skills:

```bash
bash ~/nixos-btw/scripts/repo/opencode-skills.sh
```

`install.sh` and `activate.sh` already do this automatically.
