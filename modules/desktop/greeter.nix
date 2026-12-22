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
      cursor = {
        theme = "Bibata-Modern-Ice";
        path = pkgs.bibata-cursors;
      };
      appearance.scheme = "Synced";
    };
    passwordless-sync-users = [config.my.username];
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
}
