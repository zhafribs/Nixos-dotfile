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
  lib,
  local,
  gpu,
  pkgs,
  ...
}: let
  render = import ./render.nix {
    inherit lib gpu;
    inherit (local) keyboardLayout;
  };
in {
  xdg.configFile."niri/config.kdl".text = render.configText;

  xdg.configFile."niri/noctalia.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-btw/home/apps/niri/noctalia.kdl";

  # Seed the writable keybind file if missing or empty; Niri Settings edits it
  # in place.
  home.activation.niriBinds = lib.hm.dag.entryBefore ["writeBoundary"] ''
    target="${config.home.homeDirectory}/.config/niri/binds.kdl"
    if [ ! -s "$target" ]; then
      install -D -m 0644 ${pkgs.writeText "niri-binds-default.kdl" render.binds} "$target"
    fi
  '';

  # Output blocks are a live include so Niri Displays changes can be saved to
  # outputs.local.toml and applied on the next Niri start without a rebuild.
  home.activation.niriOutputs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    ${pkgs.python3}/bin/python3 ${../../scripts/desktop/niri-output-save} --render
  '';
}
