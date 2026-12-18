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

### 1. Make the USB

1. Download the **NixOS 26.11 ISO** from <https://nixos.org/download>.
2. Write it to a USB stick with Balena Etcher, Rufus, or `dd`.
3. Boot the USB in **UEFI mode**.

### 2. Connect to the internet

On the live desktop, open a terminal and run:

```bash
nmtui
```

Pick your Wi-Fi, enter the password, then quit. A wired connection just works.

### 3. Partition and mount the disk

> **This erases the disk.** Back up anything you care about first.
> Replace `/dev/nvme0n1` with your actual disk from `lsblk`.
> This example is one UEFI disk with a 512 MB boot partition and the rest as
> ext4 root. If you want LUKS, btrfs, LVM, or dual-boot, follow the
> [NixOS manual](https://nixos.org/manual/nixos/stable/#sec-installation-manual)
> instead; the installer only needs `/mnt` mounted.

```bash
lsblk
```

Find your disk, then run (example disk: `/dev/nvme0n1`):

```bash
sudo parted /dev/nvme0n1 -- mklabel gpt
sudo parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 512MiB
sudo parted /dev/nvme0n1 -- set 1 esp on
sudo parted /dev/nvme0n1 -- mkpart root ext4 512MiB 100%

sudo mkfs.fat -F 32 /dev/nvme0n1p1
sudo mkfs.ext4 /dev/nvme0n1p2

sudo mount /dev/nvme0n1p2 /mnt
sudo mkdir -p /mnt/boot
sudo mount /dev/nvme0n1p1 /mnt/boot
```

Check that `/mnt` is mounted:

```bash
findmnt /mnt
```

### 4. Get this repo and install

With `/mnt` already partitioned and mounted, run:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/zhafribs/Nixos-dotfile/main/install.sh) --fresh
```

The one-liner clones the repo into the live environment first. If you prefer to
inspect the repo before installing, clone it manually:

```bash
nix-shell -p git
git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
cd ~/nixos-btw
bash install.sh --fresh
```

Edit `local.nix` if your timezone or Git identity differs from the defaults.
The installer prompts for the username and hostname below.

If GitHub asks for a password, use a **personal access token**, not your
account password.

The installer:

1. Detects your CPU/GPU.
2. Asks for the username and hostname you want on the new system.
3. Generates the hardware file for `/mnt`.
4. Runs `nixos-install`.
5. Asks you to set the new user's login password.
6. Copies the repo into the new user's home.

The hostname is stored in `hosts/<name>/default.nix`; it is not taken from
`local.nix`.

### 5. Reboot

```bash
sudo reboot
```

Remove the USB when the screen goes black. Log in as the user you chose.

### 6. Finish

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
| `install.sh --fresh` | **once**, from the ISO with `/mnt` mounted | Generates the hardware file, `nixos-install`s, sets the password, copies the repo. Does not partition. |
| `activate.sh` | **every rebuild** after setup | Detects hardware, creates/reuses `hosts/<profile>`, runs `nixos-rebuild switch`. |
| `scripts/system/clean-bootloaders.sh` | automatically from Limine's install hook | Removes GRUB/systemd-boot so Limine is the only bootloader. See [Bootloader](hosts.md#bootloader). |
| `scripts/repo/opencode-skills.sh` | rarely, to update skills | Installs/updates the OpenCode skills and Ponytail. |
| `scripts/system/detect-hardware.sh` | for checking detection | Shows what CPU/GPU/profile was detected. |

The call chain is `install.sh` → `activate.sh` → `nixos-rebuild switch`. Only
the last two matter once the machine is installed.

---

## Common problems

**`git: command not found`**

```bash
nix-shell -p git
```

**GitHub asks for a password and rejects it**

Create a personal access token: GitHub → Settings → Developer settings →
Personal access tokens. Use the token as the password.

**`/mnt is not a mounted NixOS root`**

You skipped the partitioning step, or the mount failed. Run `findmnt /mnt` and
go back to step 3.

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
