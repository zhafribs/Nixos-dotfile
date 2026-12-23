# Hosts, boot, and install

Machine profiles, bootloader cleanup, installing on a new machine, and kernel policy.

See also: [Architecture](ARCHITECTURE.md) · [Operations](operations.md) · [Desktop](desktop.md).

## Current machines

| Host / config | Hostname | CPU | GPU | Form |
| --- | --- | --- | --- | --- |
| `intel-nvidia` | `nixos-home` | Intel Core i5-12400F (Alder Lake, no iGPU) | NVIDIA GeForce RTX 4060 (Ada, 8 GB) | Desktop |
| `intel-nvidia-laptop` | `nixos-work` | Intel Core i7-7700HQ (Kaby Lake) | Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus) | Laptop |

`intel-nvidia` is the current desktop. `activate.sh` matches it by disk UUID,
so it stays the canonical host for this hardware.

`local.nix` holds the shared username, timezone, and Git identity. Each host
sets its own `networking.hostName`; existing hosts keep their name, and
`install.sh --fresh` prompts for a name on a new install. The fresh wizard
writes the chosen username, full name, and optional Git email into
`local.nix`, so generated hosts inherit them through `my.username` and
`my.userDescription` instead of hard-coding owner values.

The desktop uses the production NVIDIA driver with **open** kernel modules.
The laptop uses **PRIME render offload**: Umbriel and Noctalia run on the Intel GPU,
games render on the GTX 1050, and the Pascal branch (`legacy_580`, closed
modules) is selected automatically.

Kernel policy is also automatic: the desktop gets `normal`
(Stable with an LTS fallback), the laptop gets `old` (LTS only).

### Tailscale

`services.tailscale` is enabled with `openFirewall = true`, and Tailscale SSH
(`tailscale up --ssh`) is the only remote shell: the OpenSSH server is disabled
and the `ssh` client stays installed. The current desktop node is
`nixos-home-3.taila806d4.ts.net`; PhoneBox
works over Tailscale on port 8766, and the firewall allows 8766 only on
`tailscale0`. LocalSend keeps LAN discovery/transfer ports TCP/UDP 53317.
systemd-resolved uses Cloudflare DNS (`1.1.1.1`, `1.0.0.1`) as default and
Google DNS (`8.8.8.8`, `8.8.4.4`) as backup with opportunistic DNS-over-TLS
(Cloudflare/Google use TLS; Tailscale's plain MagicDNS resolver still works),
overriding DHCP DNS for normal queries while Tailscale MagicDNS keeps its own
domains; LLMNR is disabled.
HTTPS certificates are enabled in the tailnet, but no
`tailscale serve` is configured: the `*.ts.net` name has no web server until
`tailscale serve --bg 8765`. Do not use Funnel unless you intend to publish a
service. The laptop joins with `sudo tailscale up --ssh`; non-interactive
login can use a Tailscale auth key restored from the Ventoy stick. Autoconnect
is skipped cleanly when that file is absent and reads it with Tailscale's
`file:` form so the key never appears in process arguments.

### Secrets

Nothing secret is committed: this repo is public. Portable tokens live on the
Ventoy stick, outside the repo, in `Nixos Files/secrets/`:

| File | Used by |
| --- | --- |
| `github_token` | `GH_TOKEN` in fish and the git credential helper |
| `tailscale_authkey` | `services.tailscale.authKeyFile` |
| `opencode-auth.json` | `opencode auth import` (DeepSeek and other providers) |
| `opencode-go-usage` | Local Noctalia plugin fragment `99-opencode-go-usage-secret.toml` (kept out of tracked state) |

`activate.sh` copies them to `~/.config/secrets/` when they are missing and
refreshes `opencode-auth.json` when its stick copy changes; the fish OpenCode
wrapper imports only integrations OpenCode does not already have. `install.sh
--fresh` puts them in the new home before the first boot, so a fresh install
needs no manual step while the stick is mounted. Never edit the OpenCode Go
API key in Noctalia Settings; that writes it into tracked state.
If the stick is lost, revoke the tokens.

Refresh the OpenCode credentials with
`opencode auth export > "/run/media/$USER/Ventoy/Nixos Files/secrets/opencode-auth.json"`.
The chat backup (`opencode-session.json`) sits next to it.

## Bootloader

`my.boot.loader` defaults to **Limine**, and this machine uses **Limine only**.
On every rebuild, Limine installs to the ESP at `/boot`, adds a `Limine` UEFI
entry, and puts it first in the firmware boot order. This board's firmware
prefers its own fallback entry (`BootCurrent` is `UEFI OS`); both paths load
the same Limine. Secure Boot installs verify the enrolled config hash and
signature before cleanup; a verification failure aborts the rebuild instead of
replacing the known-good fallback.

### What the firmware entries mean

Your firmware boot menu (`F11`/`F12`/`Esc` at power-on) may still list old
entries:

| Entry | What it is | Use it? |
| --- | --- | --- |
| `Limine` | the NixOS boot menu from this repo | yes |
| `Linux Boot Manager` | old systemd-boot, no longer updated | no |
| `UEFI OS` / `UEFI: <disk>` | fallback file `\EFI\BOOT\BOOTX64.EFI` | **yes — it is the same Limine, and this firmware boots it by default** |

Only `Linux Boot Manager` leaves the NixOS menu, and the repo removes it
automatically. Picking `UEFI OS` boots the same Limine menu.

### Automatic cleanup (Limine only)

Limine's install hook runs `scripts/system/clean-bootloaders.sh` on every rebuild. It:

- refuses to do anything unless Limine is already installed;
- backs up the fallback file, then copies Limine over `\EFI\BOOT\BOOTX64.EFI`,
  so even the firmware fallback boots Limine;
- removes `/boot/grub`, GRUB EFI files, and GRUB firmware entries only on the
  NixOS ESP;
- removes systemd-boot (`/boot/EFI/systemd`, `/boot/loader`) and its
  `Linux Boot Manager` entry only on the NixOS ESP;
- keeps `Limine` first in `BootOrder` and preserves other disks' entries.

So the first `bash activate.sh` after this change plus a reboot leaves Limine as
the only bootloader on the NixOS ESP. Check it yourself with:

```bash
sudo efibootmgr -v      # Limine first; other disks' entries stay behind it
ls /boot/EFI            # limine/ and BOOT/, no systemd/ or grub/
```

The cleanup is also safe to run by hand:

```bash
sudo bash ~/nixos-btw/scripts/system/clean-bootloaders.sh              # dry run
sudo bash ~/nixos-btw/scripts/system/clean-bootloaders.sh --apply      # apply
```

Do not reboot until the rebuild finishes successfully. If Limine ever fails to
boot, use a NixOS live USB; the previous loaders are gone by design.

To use another loader on a different machine, set it in that host:

```nix
my.boot.loader = "systemd-boot"; # or "grub"
```

### Other operating systems (auto-detected)

`scripts/system/detect-boot-entries.py` runs during every `activate.sh` /
`nixos-rebuild switch` from `boot.loader.limine.extraInstallCommands`. It is
skipped when `my.boot.secureBoot` is on: the installer enrolls `limine.conf`'s
checksum into the signed binary, so nothing may append to the file after
signing. It:

- scans every EFI System Partition on every attached disk
- mounts each one read-only
- appends entries to `/boot/limine/limine.conf`
- aborts without replacing the existing config if any ESP cannot be scanned

Detected bootloaders:

- Windows (`EFI/Microsoft/Boot/bootmgfw.efi`)
- CachyOS / other Limine (`EFI/limine/limine_x64.efi`)
- systemd-boot, GRUB, rEFInd
- UKIs under `EFI/Linux/*.efi`
- generic `EFI/BOOT/BOOTX64.EFI` fallback

Entries use the **GPT partition UUID**, so they work across disks and partition
numbers. The NixOS ESP is skipped except for Windows on the same ESP. CachyOS
appears as `CachyOS` and opens its own Limine menu, so its kernels and snapshots
stay managed by CachyOS.

Connect the other SSD before running `activate.sh`. If you add or move an OS,
run it again to refresh the entries. No other-OS password is needed: the scan is
read-only, and only your normal sudo password is used for the rebuild.

NixOS Limine and CachyOS both use the firmware entry name `Limine`; the last
installer wins that entry. This machine keeps Limine only, so point CachyOS at
its own partition from the Limine menu instead of relying on a second firmware
entry.

## Profiles

The flake targets `x86_64-linux` (Intel/AMD CPUs and GPUs). A profile is a
small file in `profiles/` containing the matching `nixos-hardware` imports plus
`my.hardware` options:

| Profile | CPU | GPU | Form |
| --- | --- | --- | --- |
| `intel-intel` | Intel | Intel iGPU / Arc | Desktop |
| `intel-intel-laptop` | Intel | Intel iGPU | Laptop |
| `intel-amd` | Intel | AMD | Desktop |
| `intel-amd-laptop` | Intel | AMD dGPU | Laptop |
| `intel-nvidia` | Intel | NVIDIA | Desktop |
| `intel-nvidia-laptop` | Intel | NVIDIA dGPU (Optimus) | Laptop |
| `amd-intel` | AMD | Intel Arc | Desktop |
| `amd-intel-laptop` | AMD | Intel dGPU | Laptop |
| `amd-amd` | AMD | AMD GPU/APU | Desktop |
| `amd-amd-laptop` | AMD | AMD GPU/APU | Laptop |
| `amd-nvidia` | AMD | NVIDIA | Desktop |
| `amd-nvidia-laptop` | AMD | NVIDIA dGPU (Optimus) | Laptop |
| `intel-none` | Intel | none / VM | Desktop |
| `amd-none` | AMD | none / VM | Desktop |

Hybrid machines are named after the **discrete** GPU. The integrated GPU is
described separately by `my.hardware.intelIgpu` / `amdIgpu`, which the
activation script fills in from detection.

### What gets opted out

Everything hardware-specific is conditional, so unrelated pieces stay off:

- no NVIDIA GPU → NVIDIA modules are never imported, no driver installed;
- no Intel iGPU (e.g. i5-12400F) → no Intel GPU/media packages;
- no AMD GPU → no AMD firmware/media stack;
- desktop → no laptop services (`common-pc-laptop`);
- Pascal/Maxwell/Kepler → the right legacy NVIDIA branch and closed modules;
- Turing or newer → production driver + open kernel modules;
- a discrete GPU on a laptop → PRIME offload and `nvidia-offload`.

## Kernel policy

The kernel set is chosen from the profile's hardware, not hand-picked per host:

- `normal` — everything else: Stable default, LTS fallback.
- `old` — Fermi/Kepler/Maxwell/Pascal/Volta NVIDIA: LTS only.

Override a host with `my.kernelPolicy = "normal";` in its `default.nix` when
the automatic choice is not what you want.

## How a host is put together

```
profiles/intel-nvidia-laptop.nix   # static: nixos-hardware imports + CPU/GPU/form
        ↓ imported by
hosts/intel-nvidia-laptop/profile.nix   # generated: detected bus IDs + generation
        ↓ imported by
hosts/intel-nvidia-laptop/default.nix   # user preferences (username, gaming, ...)
        ↓
modules/hardware/                  # turns options into NixOS settings
```

Only `profile.nix` and `hardware-configuration.nix` are machine-generated.
`default.nix` is yours: set the username, timezone, gaming, etc. there. The
kernel policy is automatic; override it only if needed.

- `hosts/<name>/hardware-configuration.nix` — disks/filesystems, generated by
  `nixos-generate-config`. Regenerate with `--regenerate`.
- `hosts/<name>/profile.nix` — generated on every activation: imports the
  profile and records detected bus IDs and NVIDIA generation.
- `hosts/<name>/default.nix` — human-editable host settings.

## First install / reinstall after disk damage

The repo contains the whole system. The only things that are **not** in it are
user data and secrets (SSH keys, browser profiles, the signed-in Proton
session), so keep a backup of `~` too.

1. Boot the NixOS 26.11 ISO and connect to the network.
2. Clone the public repo:

   ```bash
   nix-shell -p git
   git clone https://github.com/zhafribs/Nixos-dotfile.git ~/nixos-btw
   ```

3. Partition and format the new disk (EFI `/boot`, ext4 `/`, swap), then
   generate the hardware file for **this** disk:

   ```bash
   sudo nixos-generate-config --root /mnt --show-hardware-config \
     > ~/nixos-btw/hosts/intel-nvidia/hardware-configuration.nix
   ```

   (Use `hosts/intel-nvidia-laptop` or your profile name if this machine is
   not the desktop. The file name in `hosts/` is the flake config name.)

4. Install:

   ```bash
   sudo nixos-install --flake "path:$HOME/nixos-btw#intel-nvidia"
   ```

5. Reboot, log in, restore your home backup.

## Using it on another PC / laptop

On the target machine (with this folder copied/cloned):

```bash
bash ~/nixos-btw/activate.sh --detect      # check detection first
bash ~/nixos-btw/activate.sh               # auto-create/use hosts/<profile>
```

Or create a host with an explicit name and profile:

```bash
bash ~/nixos-btw/scripts/repo/new-host.sh work-pc amd-amd-laptop
bash ~/nixos-btw/activate.sh work-pc
```

If two machines share the same profile, the second one gets a suffixed host
name (`intel-nvidia-1a2b3c4d`) automatically instead of overwriting the first
machine's disk configuration. Use `--host` if you prefer a name.

### Detection details

`scripts/system/detect-hardware.sh` uses:

- `/proc/cpuinfo` for the CPU vendor;
- `lspci`/sysfs for GPU vendors and PCI bus IDs;
- `/sys/class/dmi/id/chassis_type` and battery presence for laptop vs desktop;
- the NVIDIA model name (`GTX 10xx`, `RTX 40xx`, ...) for the driver branch.

If the NVIDIA generation is misdetected (rare rebadged mobile GPUs), override
it for one run:

```bash
NVIDIA_GENERATION=pascal bash ~/nixos-btw/activate.sh
```

Accepted values: `auto`, `fermi`, `kepler`, `maxwell`, `pascal`, `volta`,
`turing`, `ampere`, `ada-lovelace`, `blackwell`.

### NVIDIA driver notes

| GPU generation | Driver branch | Open modules |
| --- | --- | --- |
| Fermi (GTX 4xx/5xx) | `legacy_390` | no |
| Kepler (GTX 6xx/7xx) | `legacy_470` | no |
| Maxwell (GTX 9xx) / Pascal (GTX 10xx) / Volta | `legacy_580` | no |
| Turing (RTX 20xx, GTX 16xx) and newer | `production` | yes |

`auto` assumes Turing or newer. This is only a fallback; `activate.sh` writes
the detected generation into `profile.nix`.

On a laptop with a MUX switch, set `my.hardware.nvidia.prime = false` in
`hosts/<name>/default.nix` to run NVIDIA-only instead of PRIME offload.

### Intel notes

`my.hardware.intelVaapiDriver` defaults to `iHD` (Broadwell and newer); use
`"i965"` for very old iGPUs. `my.hardware.intelComputeRuntime = "legacy"`
selects Intel's legacy OpenCL runtime for Gen8–Gen11 (the Omen host sets this
for Kaby Lake).
