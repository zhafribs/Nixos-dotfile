# Noctalia Greeter on greetd.
{
  config,
  lib,
  pkgs,
  ...
}: let
  greeterUser = config.services.greetd.settings.default_session.user;
  greeterGroup = let
    g = config.users.users.${greeterUser}.group or "";
  in
    if g != ""
    then g
    else "greeter";

  # Base declarative settings (keyboard, cursor, default session). The refresh
  # rate is not baked in: the greeter-config hook layers the session's own
  # per-output modes from the machine-local outputs state before greetd starts,
  # so any host follows whatever the monitor widget / Umbriel Settings / Niri
  # Displays picked and keeps the EDID preferred mode when nothing is pinned.
  baseToml = (pkgs.formats.toml {}).generate "greeter-base.toml" config.services.displayManager.noctalia-greeter.settings;
in {
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      keyboard.layout = config.my.keyboardLayout;
      keyboard.numlock = true;
      session.default = "umbriel";
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
  };

  # The stock module materializes greeter.toml as a build-time tmpfiles L+
  # symlink. Replace that with the regular file the preStart hook rewrites from
  # base settings plus the current session refresh rates.
  systemd.tmpfiles.settings."10-noctalia-greeter"."/var/lib/noctalia-greeter/greeter.toml" = lib.mkForce {};

  systemd.services.greetd.preStart = ''
    ${pkgs.python3}/bin/python3 ${../../scripts/system/greeter-config.py} \
      ${baseToml} \
      /var/lib/noctalia-greeter/greeter.toml \
      ${greeterUser} ${greeterGroup} \
      ${config.users.users.${config.my.username}.home}/.config/umbriel/umbriel-outputs.toml
  '';

  # The Umbriel compositor, session package, systemd units, and portal backend
  # are installed by modules/compositors/umbriel.nix via programs.umbriel.

  # The greeter's own wlroots compositor needs DRM/input devices.
  users.users.greeter.extraGroups = ["video" "render" "input"];

  # nixpkgs' noctalia-greeter module (1.7.1) does not export XDG_DATA_DIRS, so
  # the greeter cannot see the niri session directory. Upstream's own module
  # sets it; do the same here.
  services.greetd.settings.default_session.command = lib.mkForce (
    "${pkgs.coreutils}/bin/env XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share "
    + "${config.services.displayManager.noctalia-greeter.package}/bin/noctalia-greeter-session"
  );
}
