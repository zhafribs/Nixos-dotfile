# RustDesk unattended on NixOS (Niri + Umbriel)

This is how the repo makes RustDesk work unattended on Wayland, including at
the greetd login screen, under both Niri and Umbriel.

## Why the normal package fails

`pkgs.rustdesk-flutter` needs the **RemoteDesktop** XDG portal. On Niri the
GNOME portal backend provides `ScreenCast` but not `RemoteDesktop`, so RustDesk
cannot create a capture session
([rustdesk/rustdesk#16077](https://github.com/rustdesk/rustdesk/issues/16077)).
The portal also asks for consent, which is the opposite of unattended access.

RustDesk publishes an **unattended Wayland** preview that captures through
**DRM/KMS** instead. It bypasses the portal, so it also works before login and
at the greeter. See the upstream post:
<https://rustdesk.com/blog/unattended-remote-access-wayland/>.

The repo packages that build in
[`pkgs/rustdesk-unattended/default.nix`](https://github.com/zhafribs/Nixos-dotfile/blob/main/pkgs/rustdesk-unattended/default.nix)
(version 1.5.3) and runs it as a root systemd service.

## The pieces

### 1. RustDesk package

`pkgs/rustdesk-unattended/default.nix` unpacks the official `.deb` and:

- patches `librustdesk.so`'s RUNPATH, because `--service` re-executes the ELF
  through `sudo` and bypasses the shell wrapper; the RUNPATH includes
  `/run/opengl-driver/lib` for the NVIDIA driver;
- wraps `rustdesk` with the right `LD_LIBRARY_PATH`, GStreamer/PipeWire plugin
  paths and `PATH`;
- puts the NixOS setuid sudo path (`/run/wrappers/bin`) and the `sudo` shim
  ahead of the rest of `PATH`.

### 2. libdrmtap with EGL detiling

The official `.deb` ships a CPU-only `libdrmtap`. NVIDIA's blocklinear scanout
has no CPU deswizzler, so DRM capture failed and RustDesk fell back to the
portal. [`pkgs/libdrmtap/default.nix`](https://github.com/zhafrisbs/Nixos-dotfile/blob/main/pkgs/libdrmtap/default.nix)
builds **libdrmtap 0.5.12** with `-Degl=enabled` and `-Dhelper=disabled`, and
patches the `libEGL.so.1` / `libGLESv2.so.2` paths.

RustDesk's `.deb` hardcodes the absolute path
`/usr/lib/rustdesk/libdrmtap.so.0`. The service's `preStart` creates that
directory and symlinks the Nix store library there, so DRM capture is enabled
at startup.

### 3. The root service

[`modules/desktop/rustdesk.nix`](https://github.com/zhafrisbs/Nixos-dotfile/blob/main/modules/desktop/rustdesk.nix)
runs:

```nix
systemd.services.rustdesk = {
  wantedBy = ["multi-user.target"];
  requires = ["network.target"];
  after = ["systemd-user-sessions.service" "network.target"];
  serviceConfig.ExecStart = "${rustdesk}/bin/rustdesk --service";
  serviceConfig.Restart = "on-failure";
};
```

It also enables:

- `hardware.uinput` and adds the user to the `uinput` group, because RustDesk
  injects keyboard/mouse through `/dev/uinput` on Wayland;
- `PULSE_LATENCY_MSEC=60` and `PIPEWIRE_LATENCY=1024/48000` for audio.

The root service starts at boot and captures through DRM/KMS. That is why it
works at the **greeter** and inside **Niri** or **Umbriel** without a portal
dialog.

### 4. The sudo shim

RustDesk's root service starts the per-user `--server` with `sudo`. `sudo`
filters `LD_LIBRARY_PATH`, so the shim intercepts the `rustdesk` argument and
re-injects:

```text
LD_LIBRARY_PATH
GST_PLUGIN_SYSTEM_PATH_1_0
```

through `env` before calling `/run/wrappers/bin/sudo`. Without this, the user
server starts without the NVIDIA/EGL and GStreamer libraries.

### 5. The tray app

The unattended service is independent of the compositor. The tray app is only
for the UI and is started by each session:

- Niri: `spawn-at-startup "rustdesk" "--tray"` in
  [`home/niri/settings.nix`](https://github.com/zhafribs/Nixos-dotfile/blob/main/home/niri/settings.nix)
- Umbriel: `"rustdesk --tray"` in
  [`home/apps/umbriel/config.d/general.toml`](https://github.com/zhafribs/Nixos-dotfile/blob/main/home/apps/umbriel/config.d/general.toml)

## First-time setup

1. Open RustDesk (tray) and set a **permanent password** under
   **Settings → Security**. Note the ID.
2. Rebuild:
   ```bash
   bash ~/nixos-btw/activate.sh
   ```
3. Check the service:
   ```bash
   systemctl status rustdesk
   journalctl -u rustdesk -b --no-pager
   ```
4. Connect from another device with the ID and permanent password. Try it
   while logged out at the greeter as well.

### ID/password handoff

The ID and permanent password live in `RustDesk.toml`. On the **first** service
start, `preStart` copies `~/.config/rustdesk/RustDesk.toml` and
`RustDesk2.toml` to `/root/.config/rustdesk` if the root config does not already
exist. That preserves the ID/password you already use in the tray app instead
of generating a second identity.

If you change the password later, copy the config manually (both files are
credential-bearing, so keep mode `600`):

```bash
sudo systemctl stop rustdesk
sudo install -d -m 700 /root/.config/rustdesk
sudo install -m 600 ~/.config/rustdesk/RustDesk.toml /root/.config/rustdesk/RustDesk.toml
if [ -f ~/.config/rustdesk/RustDesk2.toml ]; then
  sudo install -m 600 ~/.config/rustdesk/RustDesk2.toml /root/.config/rustdesk/RustDesk2.toml
fi
sudo systemctl start rustdesk
```

Do not commit `RustDesk.toml`; it contains the ID and password.

## Verify DRM capture

```bash
ls -l /usr/lib/rustdesk/libdrmtap.so.0
systemctl status rustdesk
journalctl -u rustdesk -b --no-pager | grep -iE 'drm|egl|portal|error'
```

The symlink should point into the Nix store. If RustDesk falls back to a portal
or shows a black screen, check:

- the `libdrmtap.so.0` symlink exists;
- `librustdesk.so` has `/run/opengl-driver/lib` in its RUNPATH;
- the NVIDIA driver is present (`/run/opengl-driver/lib`);
- the service log for `libdrmtap`, EGL or `uinput` errors.

## Notes and security

- The service runs as **root** and the package is upstream binary native code.
  Enable it only if you trust RustDesk and protect the permanent password.
- `uinput` membership allows input injection; keep the group limited.
- Public RustDesk relay uses outbound connections, so no inbound port is opened
  by this module. A self-hosted relay needs its own firewall rules.
- The unattended build is an upstream preview; pin/update the version in
  `pkgs/rustdesk-unattended/default.nix` when needed.
