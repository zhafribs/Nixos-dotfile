# Noctalia Greeter on greetd.
{
  config,
  lib,
  pkgs,
  ...
}: {
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      keyboard.layout = config.my.keyboardLayout;
      keyboard.numlock = true;
      session.default = "niri";
    };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
  };

  # Umbriel as an additional compositor session. The greeter sorts sessions
  # alphabetically by Name, so it appears after Niri and Steam.
  services.displayManager.sessionPackages = [pkgs.umbriel];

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
