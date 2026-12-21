# Pinned Noctalia plugins with our local patches, plus copies of the enabled
# official/community plugins. Activation mirrors this directory into the XDG
# data dir so Noctalia's inotify watchers do not watch /nix/store, where
# `nix store optimise` can rewrite files and trigger reload loops.
{
  pkgs,
  noctalia-official-plugins,
  noctalia-community-plugins,
}: let
  niriDisplays =
    pkgs.runCommand "noctalia-plugin-niri-displays" {
      nativeBuildInputs = [pkgs.patch];
    } ''
      cp -a ${noctalia-community-plugins}/niri-displays $out
      chmod -R u+w $out
      patch -d $out -p1 --fuzz=0 < ${../patches/noctalia-niri-displays.patch}
    '';

  keybindCheatsheet =
    pkgs.runCommand "noctalia-plugin-keybind-cheatsheet" {
      nativeBuildInputs = [pkgs.patch];
    } ''
      cp -a ${noctalia-community-plugins}/keybind-cheatsheet $out
      chmod -R u+w $out
      patch -d $out -p1 --fuzz=0 < ${../patches/noctalia-keybind-cheatsheet-optional.patch}
      patch -d $out -p1 --fuzz=0 < ${../patches/noctalia-keybind-cheatsheet-budget.patch}
    '';

  localPlugins = pkgs.runCommand "noctalia-local-plugins" {} ''
    mkdir -p $out
    cp -a ${noctalia-official-plugins}/umbriel-companion $out/umbriel-companion
    cp -a ${noctalia-community-plugins}/nix-monitor $out/nix-monitor
    cp -a ${noctalia-community-plugins}/system-monitor $out/system-monitor
    cp -a ${noctalia-community-plugins}/umbriel-monitor-control $out/umbriel-monitor-control
    cp -a ${noctalia-community-plugins}/opencode-go-usage $out/opencode-go-usage
    cp -a ${niriDisplays} $out/niri-displays
    cp -a ${keybindCheatsheet} $out/keybind-cheatsheet
  '';
in {
  inherit niriDisplays keybindCheatsheet localPlugins;
}
