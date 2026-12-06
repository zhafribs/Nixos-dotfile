# Handoff

Last updated: 2026-12-05
Repo: ~/nixos-btw
HEAD at writing: 2f70e09
Hosts:
- desktop: intel-nvidia -> hostname nixos-home (i5-12400F + RTX 4060)
- laptop: intel-nvidia-laptop -> hostname nixos-work (i7-7700HQ + GTX 1050)

This is the fast path for a fresh session. Read `README.md`,
`docs/ARCHITECTURE.md` and `AGENTS.md` too; this file is the live state.

## Snapshot

- NixOS 26.11, Niri + Noctalia. Flake at `~/nixos-btw`.
- Username and repo path: `zhafrisbs`, `~/nixos-btw`.
- CI: GitHub `zhafribs/Nixos-dotfile`, `check.yml`; green at 2f70e09.
- Tailscale: `nixos-home` 100.115.72.7; phone `oppo-reno4-pro`
  100.67.239.74; MagicDNS `nixos-home.taila806d4.ts.net`.
- The running system may lag the repo; run `rebuild` to apply.
- Project policy: Ponytail, verify before claiming done, no secrets in git.

## Current setup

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
- PhoneBox UI page/setting/shortcut edits are reverted on `rebuild`; update
  the repo files to make them permanent.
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
- The laptop `nixos-work` is not on the tailnet yet; install Tailscale and log
  in there before SSHing from it.

### Wallpaper and theming

- Wallpaper: `home/apps/noctalia/wallpapers/current.jpg`, exposed at
  `/etc/wallpapers/current.jpg`.
- `scripts/sync-wallpaper.sh --capture` copies the current Noctalia wallpaper
  into the repo; `--apply` points Noctalia back at `/etc/wallpapers/current.jpg`
  and reapplies templates.
- `rebuild` and `update` capture; `activate.sh` applies; `pull` only applies;
  `push` syncs the image to the other machine.
- Stylix generates its palette from the repo wallpaper. `base16Scheme` was
  removed; `modules/catppuccin-mocha.yaml` remains as a fallback.
- CI builds `config.stylix.generated.json` before
  `nix flake check --no-build`, because the generated palette is an
  import-from-derivation.
- Noctalia GUI colours (kitty/btop/GTK/Qt) use Noctalia's wallpaper palette
  (`m3-tonal-spot`). Stylix uses its own image generator for the CLI. Both
  follow the wallpaper, but they are not byte-identical.
- Stylix active on: fish, starship, bat, fzf, TTY console, Limine,
  GtkSourceView/GNOME Text Editor, fonts.
- Stylix disabled on: kitty, btop, GTK, Qt, KDE, opencode. Noctalia owns those
  GUI configs.
- Cursor is Bibata everywhere: dconf `org/gnome/desktop/interface`, GTK
  settings.ini, xsettingsd, Niri, and `XCURSOR_THEME`.
- Solid `color:#...` wallpapers cannot be captured as the repo image and are
  skipped.
- Noctalia state (`home/apps/noctalia/state/settings.toml`) is shared; it now
  has both HDMI-A-1 and eDP-1 wallpaper entries. Monitor/favourite paths are
  machine-specific and harmless.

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
  `obs-backgroundremoval`; CUDA hosts also get `obs-ai-matting` and
  `obs-frackground`.
- `obs-frackground` 0.1.0-alpha.2 (RVM MobileNetV3 FP16, model bundled,
  async worker) and `obs-ai-matting` 0.2.0 (RVM ResNet50, model under
  `~/.local/share/obs-ai-matting/models`) both link the CUDA ONNX Runtime
  from `pkgs/obs-frackground` and `pkgs/obs-ai-matting`.
- Frackground tested at 1080p30: CUDA provider available, 5–10 ms inference,
  60 fps, ~7.5% CPU. A fixed A/B with each filter alone showed that both
  AI Matting and Frackground produce a soft RVM matte; on a white background
  both leave a soft halo. Frackground `edge_softness 0` sharpens slightly;
  AI Matting exposes `alpha_gamma` (try `1.5`) for a harder edge.
- Use Frackground with a background image/blur if you want the soft-hair look.
  For a hard cutout on plain white, the old `Background Removal` MediaPipe
  threshold is sharper, but CPU-bound.
- OBS hides the Frackground filter from the add-filter menu because it
  declares async flags; it is added directly to the camera as **Frackground**.
  Toggle it with `AI Background (Matting)` in the camera's Filters window.
  If it is removed, re-add it with OBS WebSocket `CreateSourceFilter`
  (`filterKind = "obs_frackground_filter"`).
- Use one background filter at a time; disable the old `Background Removal`
  filter before testing either RVM plugin.
- On CUDA-capable NVIDIA hosts (Turing and newer, currently the desktop)
  `obs-backgroundremoval` is overridden to 1.5.0 and built against an
  `onnxruntime` with `cudaSupport`; select **GPU - CUDA** under
  **Inference device**. Pascal/Volta hosts keep the nixpkgs CPU build.
- The first CUDA build compiles ONNX Runtime's CUDA provider from source. The
  CUDA runtime packages are unfree and not in the public cache; the custom
  build is not optional in nixpkgs.
- `modules/system/nix.nix` adds the official CUDA cache
  (`https://cache.nixos-cuda.org`). It has cuDNN/cuTENSOR but **not** our
  custom ONNX Runtime (404), so it does not remove the ORT compile.
  `cuTENSOR` is not a dependency of the ORT CUDA provider.
- `scripts/obs-cuda-cache.sh save` creates a portable binary cache of the
  CUDA ORT + background plugins (~5.1 GB). Upload the directory/tarball to
  Google Drive; on another PC with the same flake commit, run
  `scripts/obs-cuda-cache.sh restore <dir>` and then `activate.sh`. This is
  the no-compile path for a second machine.
- `modules/desktop/obs.nix` creates `/nix/var/nix/gcroots/obs-*` via
  systemd-tmpfiles for the CUDA ORT and plugins. The `clean` alias is
  `nh clean all --keep-since 7d --keep 3`; it keeps the current generation,
  and the roots protect the CUDA build if you later switch generations.
- Tested live at 1080p30 with CUDA: MediaPipe, threshold `0.4`, mask expansion
  `-1`, smooth contour `0.6`, feather `0.05`, mask every frame, temporal smooth
  `0.8`, image similarity on at `35`. This gives a sharp cutout.
- RVM with the soft matte (threshold off) preserves hair but leaves a white
  halo on a white background; use it only with a background image or blur.
- CUDA accelerates inference, not the CPU-side frame resize/contour; 1080p30
  still costs ~80% CPU. Use 720p30 or mask every 2 frames to lower it.
- Background removal is a filter on the camera source: select the video
  capture device, then Filters → `+` → Background Removal.
- Restart OBS after a rebuild; a running instance does not load new plugins.

### fastfetch

- `home/apps/fastfetch/config.jsonc` (Gruvbox), symlinked in `home/files.nix`.
- Keys are padded with trailing spaces; keep the padding when editing.
- The CPU line uses a command module:
  `Intel(R) Core(TM) i5-12400F 12c @ 4.40 GHz`.
- Not related to Stylix or Noctalia.

## Workflows

```fish
rebuild   # capture wallpaper, switch, apply wallpaper/templates, PhoneBox sync
update    # capture wallpaper, bump PhoneBox, flake update, switch
pull      # git pull + switch + apply wallpaper
push      # commit all changes + push (git-sync.sh)
clean     # nh clean all --keep-since 7d --keep 3
```

Manual helpers:

```bash
bash ~/nixos-btw/scripts/phonebox-sync
bash ~/nixos-btw/scripts/sync-wallpaper.sh --capture
bash ~/nixos-btw/scripts/sync-wallpaper.sh --apply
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
  `lan-cert.pfx` are local. No sops yet.
- Do not disable Firefox Sync/password manager/autofill.
- `Alt+F4` is the mic switch, not close-window; apps/games do not receive it.
- `Mod+Shift+R` is Niri resize, not reload. Use
  `niri msg action load-config-file`.
- GPU power limit never above 115 W. No CachyOS/lantian, no NUR, no VS Code;
  OpenCode is primary.
- Hostnames stay `nixos-home`/`nixos-work`; hardware UUIDs are per host.
- PhoneBox UI page/setting/shortcut edits revert on the next rebuild.
- Changing wallpaper needs `rebuild` to capture and regenerate the Stylix
  palette; then `push`, then `pull` on the laptop.
- After the alias change, open a new fish shell so the new `rebuild` alias
  (with wallpaper capture) is active.
- Tailscale SSH is enabled; ordinary OpenSSH has no keys. The short
  `nixos-home` on the host is `127.0.0.2`; use the FQDN or `100.x`.
- HTTPS certificates alone do not serve a page; `tailscale serve` does.
  `tailscale funnel` publishes a service to the internet; use only on purpose.
- The current flake is desktop-first; a server host still needs its own
  module/type handling.

## Pending checks

- `rebuild`, then verify Firefox policies in `about:policies`, that Sync is
  still signed in, and that Pywalfox colours apply.
- Test wallpaper capture/apply on the laptop (`push`/`pull`).
- Test PhoneBox Page 4 Discord controls on the phone; pair the laptop and
  enter the per-machine Discord credentials.
- Test `Alt+F4` with Discord and TeamSpeak in a call; keep both apps unmuted
  in-app.
- The generated Stylix palette is dark green for the current wallpaper; if it
  looks bad, re-add `base16Scheme = ./catppuccin-mocha.yaml;` in
  `modules/theming.nix`.
- Laptop has no TeamSpeak; Spotify account integration is not done.
- Noctalia state has both HDMI-A-1 and eDP-1 entries; harmless.
- Tailscale SSH is available; no OpenSSH keys exist. Use Tailscale SSH, or
  add a public key for ordinary SSH.
- If the PhoneBox settings/panel should open in a browser from the phone, run
  `tailscale serve --bg 8765`; the HTTPS certificate alone does not serve a page.
- The laptop is not on Tailscale yet.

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
