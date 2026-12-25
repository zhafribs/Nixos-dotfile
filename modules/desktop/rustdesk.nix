# RustDesk unattended Wayland/DRM service.
#
# The normal `rustdesk-flutter` build needs the RemoteDesktop portal, which
# niri's GNOME portal backend does not provide (rustdesk/rustdesk#16077).
# This uses the official unattended-Wayland build, which captures via DRM/KMS
# and also works at the greetd login screen.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # RustDesk's root service starts the per-user --server with sudo. sudo
  # filters LD_LIBRARY_PATH even with --preserve-env, so inject it explicitly
  # through env before the rustdesk command. The user-side libdrmtap EGL
  # converter needs the NVIDIA driver from /run/opengl-driver/lib.
  sudoShim = pkgs.writeShellScriptBin "sudo" ''
    args=("$@")
    out=()
    injected=0
    for arg in "''${args[@]}"; do
      case "$arg" in
        */share/rustdesk/rustdesk)
          if [ "$injected" = 0 ]; then
            out+=("${pkgs.coreutils}/bin/env" \
              "LD_LIBRARY_PATH=$LD_LIBRARY_PATH" \
              "GST_PLUGIN_SYSTEM_PATH_1_0=$GST_PLUGIN_SYSTEM_PATH_1_0")
            injected=1
          fi
          ;;
      esac
      out+=("$arg")
    done
    exec /run/wrappers/bin/sudo "''${out[@]}"
  '';
  libdrmtap = pkgs.callPackage ../../pkgs/libdrmtap/default.nix {};
  rustdesk = pkgs.callPackage ../../pkgs/rustdesk-unattended/default.nix {inherit sudoShim;};
  user = config.my.username;
  home = config.users.users.${user}.home;
in {
  environment.systemPackages = [rustdesk];

  # RustDesk injects input through /dev/uinput on Wayland.
  hardware.uinput.enable = true;
  users.groups.uinput.members = [user];

  systemd.services.rustdesk = {
    description = "RustDesk remote desktop (unattended Wayland/DRM)";
    # Disabled for the hard-lockup test; restore ["multi-user.target"] to re-enable.
    wantedBy = lib.mkForce [];
    requires = ["network.target"];
    after = ["systemd-user-sessions.service" "network.target"];
    environment = {
      PULSE_LATENCY_MSEC = "60";
      PIPEWIRE_LATENCY = "1024/48000";
    };

    # First start after switching to the DRM build: reuse the user's existing
    # RustDesk ID/password instead of generating a new one. Later service
    # updates are left alone.
    preStart = ''
      # The official .deb dlopens the absolute path
      # /usr/lib/rustdesk/libdrmtap.so.0. Put the packaged helper there so
      # DRM capture is not disabled at startup.
      ${pkgs.coreutils}/bin/mkdir -p /usr/lib/rustdesk
      ${pkgs.coreutils}/bin/ln -sfn \
        ${libdrmtap}/lib/libdrmtap.so.0 \
        /usr/lib/rustdesk/libdrmtap.so.0

      if [ ! -f /root/.config/rustdesk/RustDesk.toml ] \
        && [ -f ${home}/.config/rustdesk/RustDesk.toml ]; then
        ${pkgs.coreutils}/bin/install -d -m 700 /root/.config/rustdesk
        ${pkgs.coreutils}/bin/install -m 600 \
          ${home}/.config/rustdesk/RustDesk.toml \
          /root/.config/rustdesk/RustDesk.toml
        if [ -f ${home}/.config/rustdesk/RustDesk2.toml ]; then
          ${pkgs.coreutils}/bin/install -m 600 \
            ${home}/.config/rustdesk/RustDesk2.toml \
            /root/.config/rustdesk/RustDesk2.toml
        fi
      fi
    '';

    serviceConfig = {
      ExecStart = "${rustdesk}/bin/rustdesk --service";
      KillMode = "mixed";
      TimeoutStopSec = 30;
      LimitNOFILE = 100000;
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # RustDesk's respawned --server blocks suspend in nvidia_uvm while the
  # kernel freezes tasks; stop it before sleep and restart it afterward only
  # if it was active before sleep.
  powerManagement.powerDownCommands = ''
    if ${config.systemd.package}/bin/systemctl is-active --quiet rustdesk.service; then
      ${pkgs.coreutils}/bin/touch /run/rustdesk-was-active
    else
      ${pkgs.coreutils}/bin/rm -f /run/rustdesk-was-active
    fi
    ${config.systemd.package}/bin/systemctl stop rustdesk.service
  '';
  powerManagement.resumeCommands = ''
    if [ -e /run/rustdesk-was-active ]; then
      ${pkgs.coreutils}/bin/rm -f /run/rustdesk-was-active
      ${config.systemd.package}/bin/systemctl start rustdesk.service
    fi
  '';
}
