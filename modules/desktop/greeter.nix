# Noctalia Greeter on greetd.
{
  config,
  lib,
  pkgs,
  ...
}: let
  # The Noctalia "monitor" widget writes the picked mode into the Umbriel
  # outputs include, so the greeter can start in the same refresh rate instead
  # of changing it at login. With no [output.*] mode in that file, the greeter
  # keeps the monitor's preferred mode.
  umbrielOutputs =
    (builtins.fromTOML (builtins.readFile ../../home/apps/umbriel/config.d/outputs.toml)).output
    or {};
  refreshRate = mode: let
    m = builtins.match "([0-9]+)x([0-9]+)@([0-9]+(\\.[0-9]+)?)" mode;
  in
    if m == null
    then null
    else builtins.elemAt m 2;
  refreshRates = builtins.concatStringsSep "; " (builtins.concatLists (
    lib.mapAttrsToList (name: output: let
      hz = refreshRate (output.mode or "");
    in
      lib.optional (hz != null) "${name}:${hz}")
    umbrielOutputs
  ));
in {
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings =
      {
        keyboard.layout = config.my.keyboardLayout;
        keyboard.numlock = true;
        session.default = "umbriel";
      }
      // lib.optionalAttrs (refreshRates != "") {
        output.refresh_rate = refreshRates;
      };
    cursorTheme = {
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Ice";
    };
  };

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
