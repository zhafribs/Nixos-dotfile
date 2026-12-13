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

  # Umbriel is the only enabled session right now. Niri and the Steam Gaming
  # Mode session are disabled in their modules and can be re-enabled later.
  services.displayManager.sessionPackages = [pkgs.umbriel];

  # Umbriel's start script runs the compositor as the user unit
  # umbriel.service, so install the package's user units and make the CLI and
  # its effect shaders available.
  environment.systemPackages = [pkgs.umbriel];
  environment.pathsToLink = ["/share/umbriel/effects"];
  systemd.packages = [pkgs.umbriel];
  systemd.user.services.umbriel = {
    restartIfChanged = false;
    enableDefaultPath = false;
  };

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
