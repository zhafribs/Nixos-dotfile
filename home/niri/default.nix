# niri config split into Nix sources; rendered to ~/.config/niri/config.kdl.
#
# Edit these files, then `rebuild` (niri reloads on change, or run
# `niri msg action load-config-file`).
#   settings.nix  input/output/layout/autostart
#   binds/        keybinds (data, grouped by section)
#   rules.nix     window/layer rules
#
# noctalia.kdl stays a live symlink into home/apps/niri because Noctalia
# rewrites the palette and theme values. outputs.kdl is generated from
# home/apps/umbriel/config.d/outputs.local.toml by niri-output-save (and by
# activation after a rebuild). binds.kdl is a writable local copy seeded from
# these Nix defaults on first activation, so Niri Settings can edit keybinds.
{
  config,
  keyboardLayout,
  lib,
  gpu,
  pkgs,
  niriSettings,
  ...
}: let
  render = import ./render.nix {
    inherit lib gpu keyboardLayout;
  };
  niriSettingsPkg = niriSettings.packages.${pkgs.stdenv.hostPlatform.system}.default;
in {
  xdg.configFile."niri/config.kdl".text = render.configText;

  xdg.configFile."niri/noctalia.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-btw/home/apps/niri/noctalia.kdl";

  # Seed the writable keybind file if missing or empty; Niri Settings edits it
  # in place. Migrate the legacy keybind fixes and drop the removed monitor
  # power binds without touching custom edits.
  home.activation.niriBinds = lib.hm.dag.entryBefore ["writeBoundary"] ''
    target="${config.home.homeDirectory}/.config/niri/binds.kdl"
    if [ ! -s "$target" ]; then
      install -D -m 0644 ${pkgs.writeText "niri-binds-default.kdl" render.binds} "$target"
    elif ${pkgs.gnugrep}/bin/grep -qF \
      -e 'Mod+Ctrl+V hotkey-overlay-title="Toggle floating" { toggle-window-floating; }' \
      -e '{ spawn "systemctl hibernate"; }' \
      -e 'Mod+Shift+P hotkey-overlay-title="Power off monitors" { power-off-monitors; }' \
      -e 'Mod+Shift+Ctrl+P hotkey-overlay-title="Power on monitors" { power-on-monitors; }' \
      "$target"; then
      ${pkgs.gnused}/bin/sed -i \
        -e 's|^    Mod+Ctrl+V hotkey-overlay-title="Toggle floating" { toggle-window-floating; }$|    Mod+Shift+V hotkey-overlay-title="Toggle floating" { toggle-window-floating; }|' \
        -e 's|{ spawn "systemctl hibernate"; }|{ spawn "systemctl" "hibernate"; }|' \
        -e '/^    Mod+Shift+P hotkey-overlay-title="Power off monitors" { power-off-monitors; }$/d' \
        -e '/^    Mod+Shift+Ctrl+P hotkey-overlay-title="Power on monitors" { power-on-monitors; }$/d' \
        "$target"
    fi
    if [ -f "$target" ] && ${pkgs.gnugrep}/bin/grep -qF \
      'Mod+Shift+Slash hotkey-overlay-title="Keybind cheatsheet" { spawn-sh "noctalia msg panel-toggle soul/umbriel-keybinds:panel"; }' \
      "$target"; then
      ${pkgs.gnused}/bin/sed -i \
        -e 's|^    Mod+Shift+Slash hotkey-overlay-title="Keybind cheatsheet" { spawn-sh "noctalia msg panel-toggle soul/umbriel-keybinds:panel"; }$|    Mod+Shift+Slash hotkey-overlay-title="Keybind cheatsheet" { spawn-sh "noctalia msg panel-toggle kenn/keybind-cheatsheet:cheatsheet"; }|' \
        "$target"
    fi
  '';

  # Output blocks are a live include so Niri Displays changes can be saved to
  # outputs.local.toml and applied on the next Niri start without a rebuild.
  home.activation.niriOutputs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.python3}/bin/python3 ${../../scripts/desktop/niri-output-save} --render
  '';

  # Persistent display-profile watcher: stays idle until an auto-switch profile
  # matches a newly connected display set, so plugging/unplugging works after
  # reboot without opening Niri Settings first.
  systemd.user.services.niri-settings-profiles = {
    Unit = {
      Description = "Niri Settings display profile auto-switch watcher";
    };
    Service = {
      Type = "simple";
      ExecStart = "${niriSettingsPkg.backend}/bin/niri-settings-backend --backend-profile-watch-persistent --config ${config.xdg.configHome}/niri/config.kdl --managed ${config.xdg.configHome}/niri/niri-settings.kdl --outputs ${config.xdg.configHome}/niri/outputs.kdl";
      Restart = "on-failure";
      RestartSec = 5;
      Environment = [
        "HOME=${config.home.homeDirectory}"
        "XDG_CONFIG_HOME=${config.xdg.configHome}"
        "XDG_STATE_HOME=${config.xdg.stateHome}"
        "PATH=/run/current-system/sw/bin:${config.home.profileDirectory}/bin:/run/wrappers/bin:/usr/bin:/bin"
      ];
    };
    Install.WantedBy = ["default.target"];
  };
}
