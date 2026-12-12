# Handoff

Last updated: 2026-12-12
Repo: ~/nixos-btw
HEAD at writing: 0e460ec
Hosts:
- desktop: intel-nvidia -> hostname nixos-home (i5-12400F + RTX 4060)
- laptop: intel-nvidia-laptop -> hostname nixos-work (i7-7700HQ + GTX 1050)

This is the fast path for a fresh session. Read `README.md`,
`docs/ARCHITECTURE.md` and `AGENTS.md` too; this file is the live state.

## Snapshot

- NixOS 26.11, Niri + Noctalia. Flake at `~/nixos-btw`.
- Username and repo path: `zhafrisbs`, `~/nixos-btw`.
- CI: GitHub `zhafribs/Nixos-dotfile`, `check.yml`; green at 0231863.
- Tailscale: `nixos-home` 100.115.72.7; phone `oppo-reno4-pro`
  100.67.239.74; MagicDNS `nixos-home.taila806d4.ts.net`.
- The running system may lag the repo; run `rebuild` to apply.
- Lifting Plan Calculator comes from the `lpc` flake input
  (`github:zhafribs/lifting-plan-calculator`), installed in
  `modules/desktop/apps.nix`.
- Project policy: Ponytail, verify before claiming done, no secrets in git.

## Current setup

### System / boot warnings

- D-Bus uses the classic **`dbus-daemon`**, not `dbus-broker`. The broker
  logged every duplicate service file at error level. `dbus-broker.service`
  remains only as an alias to `dbus.service` for the switch. Do not set it
  back to `broker` without expecting the duplicate-name lines again.
- CUPS: `cupsd` runs against `/var/lib/cups`; `cupsd.conf` and
  `cups-files.conf` are regular copies refreshed in preStart. This avoids the
  `Unable to change ownership ... Bad file descriptor` errors from CUPS 2.4.20
  on NixOS symlinked configs. The Brother queue (`Brother_MFC_J3540DW_HQ`)
  uses the vendor PPD over `ipps://Brother%20MFC-J3540DW._ipps._tcp.local/`;
  only its PDF `*cupsFilter` remains, so CUPS converts PostScript and other
  input to PDF first. The queue is `BRResolution=Normal` (300 dpi) with
  `BRMonoColor=FullColor`. The vendor filter is hard-capped at A4 300 dpi (a
  600 dpi raster crashes it, and `Fine` is slow), so the 600 dpi driverless
  test is in `mfc-j3540dw.md`.
- Login keyring: greetd includes `login`'s PAM stack, so the keyring unlocks
  at login. The line `gkr-pam: unable to locate daemon control file` is
  harmless; the next lines show the stashed password and successful unlock.
  If the keyring prompts every boot, the keyring password differs from the
  login password; fix it in Seahorse or recreate `login.keyring`.
- Laptop mDNS: `hosts/intel-nvidia-laptop` sets
  `services.resolved.settings.Resolve.MulticastDNS = false`; Avahi is the
  mDNS responder. The desktop keeps both stacks.
- Laptop stale boot entries: the host activation script removes
  `/boot/loader/entries/nixos-*.conf` when `my.boot.loader = "limine"`, so
  `systemd-logind` stops warning about invalid version strings. **Tradeoff:**
  the old `Linux Boot Manager` fallback then has no NixOS entries on the
  laptop; use Limine or a live USB. CachyOS/Limine entries are untouched.
- Remaining warnings are firmware/hardware or defaults: HP ACPI/TPM (BIOS
  F.24), NVIDIA proprietary taint on Pascal (`open = false`; the open modules
  were tested and refuse GP107 with `does not include the required GPU`, so
  keep them off; desktop Ada uses open modules), CPU mitigations, CUPS
  policy/Colord, keyring daemon
  duplicate-start, accounts/systemd-homed, NetworkManager. `systemctl --failed`
  is empty.

### PhoneBox

- Agent 0.10.11 pinned in `pkgs/phonebox-agent`; `update` runs
  `scripts/update-phonebox.sh`.
- Service `phonebox.service` from `home/phonebox.nix`; its PATH includes the
  Home Manager profile (fzf/opencode fix).
- Pages: Home, Sessions, Shortcuts, Discord, Processes, Music, OBS. Page 4
  (Discord) is full width; page 7 (OBS) is the OBS Studio page.
- OBS page: the `obs` widget (6x6) shows live/recording timers, the current
  scene and scene buttons; `obs-mixer` (6x6, vertical) gives per-input volume
  and mute. Controls need `control: true` on the widget; OBS's WebSocket
  server must be enabled in OBS (Tools › WebSocket Server Settings).
- The OBS connection (`obs.enabled`, `obs.url`, `obs.password`) is
  machine-local in `~/.config/PhoneBox/config.json`; it is deliberately not in
  `settings.json`, so `phonebox-sync` does not overwrite it.
- 13 shortcut keys, including `mic-discord` and `mic-teamspeak`; icons under
  `home/apps/phonebox/icons`.
- `home/apps/phonebox/settings.json` (pages/settings) and
  `shortcuts.json`; `scripts/phonebox-sync` applies them, and `activate.sh`
  runs it on every switch.
- Pairing, LAN, Discord client ID/secret/token and other machine state stay
  local in `~/.config/PhoneBox/`.
- PhoneBox UI page/setting/shortcut edits are reverted on `rebuild`. Run
  `phonebox-save` before rebuilding (or `scripts/phonebox-save --dry-run`
  first); it copies pages, shortcuts, shared settings and icons into
  `home/apps/phonebox` and drops per-machine audio device IDs.
- Mic switch: `mic-toggle` mutes Discord/TeamSpeak at the PipeWire stream
  level; `Alt+F4` swaps. Two keys share one pushed state. Keep both apps
  unmuted in-app. `Alt+F4` is grabbed with `allow-inhibiting=false`, so games
  and apps do not receive it.
- TeamSpeak is a manual Wine install on the desktop only; the laptop has
  Discord only.
- Spotify account integration was abandoned: Spotify returns 403 because the
  app owner needs Premium. Media control through MPRIS/playerctl still works;
  Spotify is installed.
- Discord is connected as `Pokye` on the desktop; credentials/token are
  per-machine.

### Tailscale / remote access

- `services.tailscale` is enabled with `openFirewall`; OpenSSH is enabled.
- PhoneBox works over Tailscale from another ISP. The agent's `lan` is
  enabled on port 8766; the `phones` array in its config can be empty even
  when the phone app works, so do not use that array as the connection
  indicator.
- Tailscale SSH is enabled (`RunSSH: true`). There is no local SSH key pair
  and no `authorized_keys`; the Tailscale path needs none. Ordinary OpenSSH
  still needs a key if you want it.
- On the host, the short name `nixos-home` resolves through `/etc/hosts` to
  `127.0.0.2`. Use `nixos-home.taila806d4.ts.net` or `100.115.72.7` for SSH.
- HTTPS certificates are enabled in the tailnet, but `tailscale serve` has no
  config. The `*.ts.net` name has no web server until
  `tailscale serve --bg 8765`; the PhoneBox app does not use it. Avoid
  `tailscale funnel` unless you intend to publish a service.
- The laptop `nixos-work` is not on the tailnet yet; the service is already
  enabled by `network.nix`. Run `sudo tailscale up --ssh` there and finish the
  browser login. For non-interactive login, put a Tailscale auth key in sops
  as `tailscale_authkey` and set `services.tailscale.authKeyFile` +
  `extraUpFlags = [ "--ssh" ]` (snippet in `modules/system/secrets.nix`).

### Secrets (sops-nix)

- `sops-nix` is imported in `flake.nix`; settings live in
  `modules/system/secrets.nix`, encrypted data in `secrets/secrets.yaml`.
- Recipients are in `.sops.yaml`: the user age key plus the laptop host key
  (`cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age`). Secrets decrypt at
  activation to `/run/secrets/<name>`.
- The private age key is `~/.config/sops/age/keys.txt` (outside git). Copy it
  to any other machine that must decrypt, or add that host's SSH key to
  `.sops.yaml` and run `sops updatekeys secrets/secrets.yaml` before
  rebuilding it.
- Edit with `sops secrets/secrets.yaml`; declare each key under
  `sops.secrets.<name>` in `modules/system/secrets.nix`.

### Wallpaper and theming

- Wallpaper: `home/apps/noctalia/wallpapers/current.jpg`, exposed at
  `/etc/wallpapers/current.jpg`.
- `scripts/sync-wallpaper.sh` copies the current Noctalia wallpaper into the
  repo (default, also works on double-click); `--apply` points Noctalia back at
  `/etc/wallpapers/current.jpg` and reapplies templates.
- Rebuilding never touches the wallpaper: `rebuild`, `update`, `pull` and
  `activate.sh` leave it alone. Run the script yourself when you change it,
  then `push` to sync the image to the other machine.
- Stylix generates its palette from the repo wallpaper. `base16Scheme` was
  removed; `modules/catppuccin-mocha.yaml` remains as a fallback.
- CI builds `config.stylix.generated.json` before
  `nix flake check --no-build`, because the generated palette is an
  import-from-derivation.
- Noctalia GUI colours (kitty/btop/GTK/Qt) use Noctalia's wallpaper palette
  (`m3-tonal-spot`). Stylix uses its own image generator for the CLI. Both
  follow the wallpaper, but they are not byte-identical.
- Stylix active on: starship and fonts. The font targets are effectively
  no-ops: `modules/theming.nix` hardcodes the same packages and
  `fonts.fontconfig.defaultFonts` values that Stylix would add.
- Stylix disabled on: kitty, btop, GTK, Qt, KDE, opencode, fish, bat, fzf,
  GNOME Text Editor, GtkSourceView, Limine, Plymouth and the TTY console.
  Noctalia owns the GUI configs; the rest use their own defaults.
- Limine (`modules/system/boot.nix`) uses a Catppuccin Mocha theme: the NixOS
  Catppuccin wallpaper plus a matching palette, blue "NixOS" title, and
  green/yellow help text. Stylix does not generate it.
- Plymouth uses the `details` theme: it shows systemd's boot messages as text.
  `console.colors` sets the 16-colour VT palette to Catppuccin Mocha (base
  background, text foreground, Mocha accents), so the splash and TTYs are
  Catppuccin. `quiet` is intentionally absent so the messages are visible.
  Stylix's Plymouth and console themes stay disabled.
- Stylix is also disabled on fish (both the NixOS and Home Manager targets),
  so fish keeps its built-in colours. Compare with the Stylix palette before
  deciding whether to keep it.
- Brightness: the desktop has no `/sys/class/backlight`, so Noctalia uses
  DDC/CI. `hardware.i2c.enable = true` loads `i2c-dev` and adds the udev rule;
  the user is in `i2c` and `video`. Noctalia state has
  `[brightness] enable_ddcutil = true`. After a new device node or a group
  change, `sudo udevadm trigger --subsystem-match=i2c-dev` and re-login.
- Cursor is Bibata everywhere: dconf `org/gnome/desktop/interface`, GTK
  settings.ini, xsettingsd, Niri, and `XCURSOR_THEME`.
- Solid `color:#...` wallpapers cannot be captured as the repo image and are
  skipped.
- Noctalia state (`home/apps/noctalia/state/settings.toml`) is shared; it now
  has both HDMI-A-1 and eDP-1 wallpaper entries. Monitor/favourite paths are
  machine-specific and harmless.

### Power management

- Noctalia idle: lock after 5 minutes, screen off 30 seconds after the lock,
  and lock-and-suspend after 30 minutes. `pre_action_fade_seconds = 2`; the
  behaviors live in `home/apps/noctalia/config.toml`.
- Keys: `Mod+Shift+P` monitors off, `Mod+Alt+D` monitors on,
  `Mod+Shift+S` lock and suspend, `Mod+Shift+H` hibernate.
- logind: lid close suspends, docked lid is ignored, a short power-button
  press suspends and a long press powers off, the hibernate key hibernates.
- `boot.resumeDevice` is derived from the first swap device in the shared
  `modules/system/power.nix`; hibernate needs swap at least as large as RAM.
- Test hibernate on both hosts after `rebuild`; suspend is already available
  through logind and Noctalia.

### Umbriel session

- Umbriel is currently the only enabled greeter session (Niri and the Steam
  Gaming Mode session are disabled for now). It runs from its own user unit
  (`systemd.packages = [pkgs.umbriel]` in `modules/desktop/greeter.nix`).
- Config: `home/apps/umbriel/config.toml`, symlinked to
  `~/.config/umbriel/config.toml` by `home/files.nix`. It starts Noctalia and
  the tray apps, and ports the Niri keymap and window rules.
- `docs/umbriel-keybinds.md` maps every Niri key to its Umbriel action and
  lists the Umbriel actions that are still unbound, with an empty "Your key"
  column. `docs/ARCHITECTURE.md` points here.
- Validate with `XDG_CONFIG_HOME=<dir-with-umbriel/config.toml> umbriel config
  validate`; `-c` does not work for `config validate`. Reload normal rules with
  `umbriel config-replace ~/.config/umbriel/config.toml`; autostart and
  `[[workspace]]` changes need a session restart.
- Noctalia layer rules (bar/panel blur) are not ported yet; normal window rules
  are.

### Fonts (Word / Office documents)

- `modules/theming.nix` installs Carlito, Caladea and Liberation from nixpkgs
  and adds fontconfig aliases for the Windows families: Arial -> Liberation
  Sans, Times New Roman -> Liberation Serif, Cambria -> Caladea, and
  Calibri / Aptos / Aptos Display / Calibri Light -> Carlito.
- These are metric-compatible substitutes, so Word tables, spacing and page
  breaks stay put. No font binaries are committed; Nix supplies them. Aptos
  and Calibri Light have no exact metrics clone, so they are close but not
  pixel-identical.
- OnlyOffice runs in a sandbox and resolves families through the host
  fontconfig, so it picks up the aliases. It ignores the NixOS system font
  list directly (its scanner skips symlinked fonts); do not add MS font
  files back just for it.

### Firefox

- Firefox Sync is the source of truth: bookmarks, passwords, addresses/cards,
  add-ons, tabs and synced preferences. Do not disable Firefox Accounts, the
  password manager, or autofill.
- `modules/desktop/firefox.nix` applies NixOS policies: telemetry/studies/Pocket
  off, DDG default + Nix package/wiki aliases, Firefox View off, search
  suggestions off, download prompt, sponsored content off, Pywalfox extension
  installed.
- No managed Firefox profile. Current profile:
  `~/.config/mozilla/firefox/2sy5tvzm.default`.
- Noctalia `pywalfox` community template is enabled in
  `home/apps/noctalia/state/settings.toml`; Noctalia is the native host.
  Restart Firefox once after the first apply.
- The policy values are locked; changing them inside Firefox will not stick.

### OBS

- `modules/desktop/obs.nix` enables OBS with `wlrobs`, `obs-vaapi`,
  `obs-vkcapture`, `obs-pipewire-audio-capture` and
  `obs-backgroundremoval` as a fallback; CUDA hosts also get
  `obs-ai-matting`. Frackground was removed.
- `obs-ai-matting` 0.2.0 (RVM ResNet50, model under
  `~/.local/share/obs-ai-matting/models`) links the CUDA ONNX Runtime from
  `pkgs/obs-ai-matting`; the log shows `CUDA ON`, and the filter is
  **AI Background (Matting)**.
- AI Matting is a soft RVM matte; on a white background it leaves a soft
  halo. Use a background image/blur for the intended look; `alpha_gamma`
  (try `1.5`) can harden the edge. The old `Background Removal` MediaPipe
  threshold is sharper but CPU-bound.
- The old `obs-backgroundremoval` 1.5.0 is kept as a fallback; no scene uses
  it.
- On CUDA-capable NVIDIA hosts (Turing and newer, currently the desktop) the
  plugins link an `onnxruntime` with `cudaSupport`. The first CUDA build
  compiles ONNX Runtime's CUDA provider from source; the CUDA runtime
  packages are unfree and not in the public cache.
- `modules/system/nix.nix` adds the official CUDA cache
  (`https://cache.nixos-cuda.org`). It has cuDNN/cuTENSOR but **not** our
  custom ONNX Runtime (404), so it does not remove the ORT compile.
  `cuTENSOR` is not a dependency of the ORT CUDA provider. The Immich
  `LD_LIBRARY_PATH` advice is for the Python ONNX Runtime and is not needed
  here; AI Matting loads CUDA directly.
- `zhafribs.cachix.org` is **not** configured and is not used: the ORT and
  plugin narinfo return 404 there. The shared cache is the public GitHub
  release in `zhafribs/obs-cuda-cache`; the Google Drive file is a fixed
  legacy snapshot that `publish` does not update. `cachix push zhafribs`
  would upload the **full closure (~5 GB)**, not the 279 MB partial cache,
  and pushing CUDA to a public cache redistributes NVIDIA binaries.
- Current cache release: `obs-cuda-cache-9dff8c8e298d` (2026-12-09). The
  2026-12-08 flake update changed `glibc-locales` 2.44-57 → 2.44-79, which
  changed the ORT derivation and the key from `95829fb8888c`; the old release
  could not substitute, so ORT compiled again. Publish after every lock bump.
- `scripts/obs-cuda-cache.sh save` makes the small cache of only the custom
  ONNX Runtime + old plugin + AI Matting (~280 MB final; it briefly copies
  the full closure locally, then prunes). `publish` uploads it under a
  fingerprint tag in the public `zhafribs/obs-cuda-cache` repository;
  `fetch` computes the same fingerprint and downloads the matching release,
  verifying the release's `.sha256`. If the fingerprint is missing it falls
  back to the legacy `obs-cuda-cache-61ee68f` release and then Google Drive
  and warns, but exits 0; `activate.sh` then compiles because the fallback
  paths do not match. On a new host: `fetch`, then `activate.sh`.
  CUDA/cuDNN come from `cache.nixos-cuda.org`; the cache excludes them. The public cache repo
  exists because `Nixos-dotfile` is private. Cachix's `push` has no
  `--no-recursive`, so it would upload the ~5 GB closure; the small file
  cache + official CUDA cache is the better route.
- `modules/desktop/obs.nix` creates `/nix/var/nix/gcroots/obs-*` via
  systemd-tmpfiles for the CUDA ORT, old plugin and AI Matting. The `clean`
  alias is `nh clean all --keep-since 7d --keep 3`; it keeps the current
  generation, and the roots protect the CUDA build if you later switch
  generations.
- Restart OBS after a rebuild; a running instance does not load new plugins.

### fastfetch

- `home/apps/fastfetch/config.jsonc` (Gruvbox), symlinked in `home/files.nix`.
- Keys are padded with trailing spaces; keep the padding when editing.
- The CPU line uses a command module:
  `Intel(R) Core(TM) i5-12400F 12c @ 4.40 GHz`.
- Not related to Stylix or Noctalia.

## Workflows

```fish
rebuild   # switch, PhoneBox sync
update    # bump PhoneBox, flake update, switch
pull      # git pull + switch
push      # commit all changes + push (git-sync.sh)
clean     # nh clean all --keep-since 7d --keep 3
```

`update` and `pull` also re-run `direnv export fish` after a flake change, so
the dev-shell rebuild happens in the command instead of the next prompt. A
plain `git pull` that changes `flake.lock` needs one `direnv reload`.

Manual helpers:

```bash
bash ~/nixos-btw/scripts/phonebox-sync
bash ~/nixos-btw/scripts/flatpak-sync                # install/update Flathub apps
bash ~/nixos-btw/scripts/sync-wallpaper.sh           # capture (default)
bash ~/nixos-btw/scripts/sync-wallpaper.sh --apply   # restore the repo image
bash ~/nixos-btw/activate.sh [host]
```

Verify before saying done:

```bash
nix fmt
nix eval .#nixosConfigurations.intel-nvidia.config.system.build.toplevel.drvPath
nix eval .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel.drvPath
nix build --no-link .#nixosConfigurations.intel-nvidia.config.system.build.toplevel
nix build --no-link .#nixosConfigurations.intel-nvidia-laptop.config.system.build.toplevel
nix flake check --no-build
nix develop --command statix check .
nix develop --command deadnix --fail home modules
bash -n activate.sh scripts/*.sh
```

## Cautions

- Never commit secrets. `~/.config/PhoneBox/config.json` contains the Discord
  client secret; `config.json.spotify.json`, `discord-token.json` and
  `lan-cert.pfx` are local. sops-nix is configured; the private age key lives
  outside git at `~/.config/sops/age/keys.txt`.
- Do not disable Firefox Sync/password manager/autofill.
- `Alt+F4` is the mic switch, not close-window; apps/games do not receive it.
- `Mod+Shift+R` is Niri resize, not reload. Use
  `niri msg action load-config-file`.
- GPU power limit never above 115 W. No CachyOS/lantian, no NUR, no VS Code;
  OpenCode is primary.
- Hostnames stay `nixos-home`/`nixos-work`; hardware UUIDs are per host.
- PhoneBox UI page/setting/shortcut edits revert on the next rebuild.
- Changing wallpaper is manual: run `scripts/sync-wallpaper.sh` to capture it,
  then `rebuild` to regenerate the Stylix palette, then `push`; on the laptop
  `pull` and `scripts/sync-wallpaper.sh --apply`.
- After the alias change, open a new fish shell so the new `rebuild` alias
  (no wallpaper capture) is active.
- Tailscale SSH is enabled; ordinary OpenSSH has no keys. The short
  `nixos-home` on the host is `127.0.0.2`; use the FQDN or `100.x`.
- HTTPS certificates alone do not serve a page; `tailscale serve` does.
  `tailscale funnel` publishes a service to the internet; use only on purpose.
- The current flake is desktop-first; a server host still needs its own
  module/type handling.
- `graphify --code-only` indexes the shell/Python/Lua but has no Nix AST, so
  `.nix` modules are missing from its graph. Use `rg`/`read` for module wiring.
- HDR env is set by `hdr-env` at login only when `hdr-detect` sees an HDR
  display. On NVIDIA, sysfs EDID is empty, so detection uses the
  `NV_HDR_STATIC_METADATA` property. Restart the user unit after hot-plugging.

## Pending checks

- Laptop warning cleanup: after `rebuild` + reboot, expect `Version string` 0,
  mDNS 0, `Permission denied` 0, `gcr-prompter` 0, `gkr-pam` 1 (expected),
  and no failed units. The boot-entry cleanup removes the old NixOS
  systemd-boot entries on the laptop; see README **Bootloader** for the
  fallback tradeoff.
- `rebuild`, then verify Firefox policies in `about:policies`, that Sync is
  still signed in, and that Pywalfox colours apply.
- Test wallpaper capture/apply on the laptop (`push`/`pull`).
- Test PhoneBox Page 4 Discord controls on the phone; pair the laptop and
  enter the per-machine Discord credentials.
- Test `Alt+F4` with Discord and TeamSpeak in a call; keep both apps unmuted
  in-app.
- Test hibernation on both hosts after `rebuild`: `systemctl hibernate`, then
  confirm the session resumes and the lock screen appears. The laptop has
  31 GiB swap for 31 GiB RAM; verify the desktop's swap size first. If the
  desktop cannot hibernate, its swap partition is smaller than RAM.
- The generated Stylix palette is dark green for the current wallpaper; if it
  looks bad, re-add `base16Scheme = ./catppuccin-mocha.yaml;` in
  `modules/theming.nix`.
- Laptop has no TeamSpeak; Spotify account integration is not done.
- Noctalia state has both HDMI-A-1 and eDP-1 entries; harmless.
- Tailscale SSH is available; no OpenSSH keys exist. Use Tailscale SSH, or
  add a public key for ordinary SSH.
- If the PhoneBox settings/panel should open in a browser from the phone, run
  `tailscale serve --bg 8765`; the HTTPS certificate alone does not serve a page.
- Both hosts are on Tailscale now; the laptop is `nixos-work`
  (`100.100.239.6`) with key expiry disabled. The desktop still needs either
  the user age key copied to it or its SSH host key added to `.sops.yaml` +
  `sops updatekeys` before sops secrets decrypt there; its Tailscale auth key
  also needs to be reusable (or a new key issued) and key expiry disabled.

## Next project: second-hand server

- Not started; no parts or host added.
- The flake is desktop-first: `modules/default.nix` imports desktop, gaming
  and home for every host. `profiles/*-none` only sets `gpu = "none"`; it does
  not make a headless server.
- A server host needs a server module or a host-type condition that skips
  Niri/Noctalia/apps/gaming, plus the normal `activate.sh` host, hardware
  config, hostname and CI additions.
- The profile system already covers Intel/AMD CPUs with no GPU (`intel-none`,
  `amd-none`).
- Tailscale/OpenSSH can provide remote access.

## Where things live

- `modules/system`, `modules/hardware`, `modules/desktop`, `modules/gaming`,
  `modules/home.nix`, `modules/options.nix`, `modules/theming.nix`
- `hosts/intel-nvidia`, `hosts/intel-nvidia-laptop`, `profiles/`
- `home/cli.nix`, `home/files.nix`, `home/phonebox.nix`, `home/opencode.nix`,
  `home/niri/`, `home/apps/`
- `modules/desktop/firefox.nix` (Firefox policies)
- `modules/system/network.nix` (Tailscale, OpenSSH, firewall)
- `scripts/sync-wallpaper.sh`, `scripts/phonebox-sync`,
  `scripts/update-phonebox.sh`, `activate.sh`
- `pkgs/phonebox-agent`
- `flake.nix`, `local.nix`, `README.md`, `docs/ARCHITECTURE.md`,
  `docs/INSPIRATION.md`, `AGENTS.md`
- CI: `.github/workflows/check.yml` (palette build + eval + lint)

## New-session checklist

1. `cd ~/nixos-btw && git status && git log --oneline -5`
2. `bash scripts/opencode-skills.sh --check-vendor`
3. Read this file, `README.md`, `docs/ARCHITECTURE.md`, `AGENTS.md`
4. Use Ponytail; do not add unrequested abstraction or inputs
5. Verify with the commands above, then update this handoff if the state
   changed.
