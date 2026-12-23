# App config symlinks kept in the repo, so GUI edits survive rebuilds.
{
  config,
  keyboardLayout,
  lib,
  pkgs,
  ...
}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
in {
  xdg.configFile."umbriel/input-keyboard.toml".text = ''
    [input.keyboard]
    layout = "${keyboardLayout}"
  '';

  # Fresh installs generate the per-user bookmark and MangoHud paths locally
  # instead of tracking another user's home directory.
  home.activation.seedLocalUserPaths = lib.hm.dag.entryBefore ["writeBoundary"] ''
    bookmarks="${repo}/home/apps/gtk-3.0/bookmarks"
    if [ ! -e "$bookmarks" ]; then
      mkdir -p "$(dirname "$bookmarks")"
      printf 'file://%s/ProtonDrive ProtonDrive\nfile://%s nixos-btw\n' \
        "${config.home.homeDirectory}" "${repo}" > "$bookmarks"
      chmod 0644 "$bookmarks"
    fi
    mangohud="${repo}/home/apps/MangoHud/MangoHud.conf"
    if [ ! -e "$mangohud" ]; then
      mkdir -p "$(dirname "$mangohud")"
      sed "s|@HOME@|${config.home.homeDirectory}|g" \
        "${repo}/home/apps/MangoHud/MangoHud.conf.template" > "$mangohud"
      chmod 0644 "$mangohud"
    fi
  '';

  # Keep the wallpaper picker's default folder pointed at the repo copy.
  home.file."Pictures/Wallpapers".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/assets/wallpapers";

  # Umbriel session config (ported from the Niri/Noctalia setup).
  xdg.configFile."umbriel/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/config.toml";

  # The included tables. Machine-local display state is outputs.local.toml
  # (gitignored, seeded from the tracked outputs.toml default below).
  xdg.configFile."umbriel/config.d".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/config.d";

  # Local cursor effect presets (trail shifted to start at the cursor center).
  xdg.configFile."umbriel/effects".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/effects";

  # Shared overrides from umbriel-settings (app follows symlinks when writing).
  xdg.configFile."umbriel/umbriel-settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/umbriel-settings.toml";

  # Luciole settings (file picker defaults); the app follows symlinks on save.
  xdg.configFile."luciole/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/luciole/settings.toml";

  # Per-machine display overrides live outside git so they never dirty the
  # flake source tree. Seed the local state from the tracked default once.
  xdg.configFile."umbriel/umbriel-outputs.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/umbriel/config.d/outputs.local.toml";

  home.activation.seedLocalOutputs = lib.hm.dag.entryBefore ["writeBoundary"] ''
    target="${repo}/home/apps/umbriel/config.d/outputs.local.toml"
    if [ ! -e "$target" ]; then
      install -D -m 0644 ${./apps/umbriel/config.d/outputs.toml} "$target"
    fi
  '';

  # Generated Qt/KDE palettes are gitignored machine-local files. Seed them
  # once from the tracked defaults; Noctalia then rewrites them on theme apply.
  home.activation.seedLocalThemeFiles = lib.hm.dag.entryBefore ["writeBoundary"] ''
    if [ ! -e "${repo}/home/apps/qt6ct/colors/noctalia.conf" ]; then
      install -D -m 0644 ${./apps/qt6ct/colors/noctalia.default.conf} "${repo}/home/apps/qt6ct/colors/noctalia.conf"
    fi
    if [ ! -e "${repo}/home/config/kdeglobals" ]; then
      install -D -m 0644 ${./config/kdeglobals.default} "${repo}/home/config/kdeglobals"
    fi
  '';

  # Noctalia's Steam theme template writes ~/.steam/steam/steamui before
  # Steam first creates its data link. That leaves ~/.steam/steam a real
  # directory, so bin_steam.sh cannot replace it and Steam fails with
  # "Couldn't set up Steam data". Link it to the data dir before templates run.
  home.activation.steamDataLink = lib.hm.dag.entryBefore ["writeBoundary"] ''
    mkdir -p "$HOME/.local/share/Steam" "$HOME/.steam"
    if [ -d "$HOME/.steam/steam" ] && [ ! -L "$HOME/.steam/steam" ]; then
      if ! steam_other=$(find "$HOME/.steam/steam" -mindepth 1 -maxdepth 1 ! -name steamui -print -quit); then
        echo "Refusing to replace ~/.steam/steam: could not inspect its contents" >&2
        exit 1
      fi
      if [ -n "$steam_other" ]; then
        echo "Refusing to replace ~/.steam/steam: entries other than steamui exist" >&2
        exit 1
      fi
      if [ -d "$HOME/.steam/steam/steamui" ] && [ ! -e "$HOME/.local/share/Steam/steamui" ]; then
        cp -a "$HOME/.steam/steam/steamui" "$HOME/.local/share/Steam/"
      fi
      rm -rf "$HOME/.steam/steam/steamui"
      rmdir "$HOME/.steam/steam"
    fi
    ln -sfn "$HOME/.local/share/Steam" "$HOME/.steam/steam"
  '';

  # Default apps are owned by umbriel-settings; keep the file in the repo.
  xdg.configFile."mimeapps.list".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/mimeapps.list";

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
  # stays out of git. The system title bar and the built-in Modern Dark theme
  # are pinned here.
  home.activation.onlyofficeConfig = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg="$HOME/.config/onlyoffice/DesktopEditors.conf"
    if [ -f "$cfg" ]; then
      ${pkgs.gawk}/bin/awk '
        /^\[/ {
          if (general) {
            if (!titlebar) print "titlebar=system"
            if (!theme) print "UITheme=theme-night"
          }
          general = ($0 == "[General]"); titlebar = theme = 0
        }
        general && /^titlebar=/ { print "titlebar=system"; titlebar = 1; next }
        general && /^UITheme=/ { print "UITheme=theme-night"; theme = 1; next }
        { print }
        END {
          if (general) {
            if (!titlebar) print "titlebar=system"
            if (!theme) print "UITheme=theme-night"
          }
        }
      ' "$cfg" > "$cfg.tmp" && mv "$cfg.tmp" "$cfg"
    else
      mkdir -p "$(dirname "$cfg")"
      printf '[General]\ntitlebar=system\nUITheme=theme-night\n' > "$cfg"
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
