# App config symlinks kept in the repo, so GUI edits survive rebuilds.
{
  config,
  lib,
  pkgs,
  ...
}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
in {
  # Keep the wallpaper picker's default folder pointed at the repo copy.
  home.file."Pictures/Wallpapers".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/Assets/Wallpapers";

  # Umbriel session config (ported from the Niri/Noctalia setup).
  xdg.configFile."umbriel/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/config.toml";

  # Model for the obs-ai-matting OBS filter (RVM, not bundled upstream).
  xdg.dataFile."obs-ai-matting/models/rvm_resnet50.onnx".source = pkgs.fetchurl {
    url = "https://github.com/PeterL1n/RobustVideoMatting/releases/download/v1.0.0/rvm_resnet50_fp32.onnx";
    hash = "sha256-JdswD8tu4n+UGhtSyXhW6NHxPH81gX+BphL4mvDoqFw=";
  };

  # Goverlay writes here; edits land in ~/nixos-btw/home/apps/MangoHud.
  xdg.configFile."MangoHud".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/MangoHud";

  # CachyOS app configs. Noctalia's theme templates write into these dirs
  # (kitty theme, btop theme, GTK css, Qt colors), so keep them in the repo.
  xdg.configFile."kitty".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/kitty";
  xdg.configFile."btop".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/btop";
  xdg.configFile."fastfetch".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/fastfetch";
  xdg.configFile."gtk-3.0".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/gtk-3.0";
  xdg.configFile."gtk-4.0".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/gtk-4.0";
  xdg.configFile."qt6ct".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/qt6ct";
  xdg.configFile."xsettingsd".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/xsettingsd";

  # OnlyOffice owns its config (open folder, window position, printer), so it
  # stays out of git. Only the system title bar is carried declaratively.
  home.activation.onlyofficeTitlebar = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.config/onlyoffice/DesktopEditors.conf"
    if [ -f "$cfg" ]; then
      ${pkgs.gawk}/bin/awk '
        /^\[/ { if (general && !done) { print "titlebar=system"; done = 1 } general = ($0 == "[General]") }
        general && /^titlebar=/ { print "titlebar=system"; done = 1; next }
        { print }
        END { if (general && !done) print "titlebar=system" }
      ' "$cfg" > "$cfg.tmp" && mv "$cfg.tmp" "$cfg"
    else
      mkdir -p "$(dirname "$cfg")"
      printf '[General]\ntitlebar=system\n' > "$cfg"
    fi
  '';

  # OnlyOffice caches its font list; a rebuild changes the app's store path
  # but not the cache version marker, so it can keep showing the old fonts.
  # Drop the cache on every activation; the app rebuilds it at next start.
  home.activation.onlyofficeFonts = lib.hm.dag.entryAfter ["writeBoundary"] ''
    rm -rf "$HOME/.local/share/onlyoffice/desktopeditors/data/fonts"
  '';

  # KDE caches desktop entries, and the system OnlyOffice entry embeds the
  # store path, so a file manager left open across a rebuild can launch the
  # previous binary. Shadow it with a user entry whose Exec is the stable
  # /run/current-system path, then refresh the KDE service cache.
  home.activation.onlyofficeDesktopEntry = lib.hm.dag.entryAfter ["writeBoundary"] ''
    src=/run/current-system/sw/share/applications/onlyoffice-desktopeditors.desktop
    dst="$HOME/.local/share/applications/onlyoffice-desktopeditors.desktop"
    if [ -f "$src" ]; then
      mkdir -p "$(dirname "$dst")"
      ${pkgs.gnused}/bin/sed -E \
        's|^Exec=[^ ]*/bin/onlyoffice-desktopeditors|Exec=/run/current-system/sw/bin/onlyoffice-desktopeditors|' \
        "$src" >"$dst"
    fi
  '';

  home.activation.kdeServiceCache = lib.hm.dag.entryAfter ["writeBoundary" "onlyofficeDesktopEntry"] ''
    ${pkgs.kdePackages.kservice}/bin/kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
  '';

  # Root-level config files from CachyOS (KDE apps).
  xdg.configFile."kdeglobals".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/config/kdeglobals";

  # Examples — uncomment when you install/tweak these apps:
  #
  # xdg.configFile."lutris".source =
  #   config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/lutris";
  #
  # xdg.configFile."heroic".source =
  #   config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/heroic";
  #
  # xdg.configFile."someapp/config.toml".source =
  #   config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/someapp/config.toml";
}
