# Per-user config managed by home-manager.
#
# Files under ./apps are plain, editable files in THIS repo. home-manager
# symlinks the app's config directory to them, so:
#   * you (or the app's GUI) edit the file normally,
#   * the change is stored in ~/nixos-btw,
#   * no rebuild is needed for config-only edits,
#   * the same config follows you to another machine.
#
# Add a new app by creating ./apps/<app>/ and linking it below.
{
  config,
  pkgs,
  noctalia-official-plugins,
  noctalia-community-plugins,
  ...
}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
in {
  imports = [
    ./proton-drive.nix
    ./cli.nix
    ./opencode.nix
  ];

  # Noctalia templates own these app configs (they are symlinked from
  # home/apps), so keep Stylix away from them.
  stylix.targets = {
    gtk.enable = false;
    qt.enable = false;
    kitty.enable = false;
    btop.enable = false;
    kde.enable = false;
    opencode.enable = false;
  };

  home.stateVersion = "26.11";

  # ZapFast's stock entry takes the broken Intel/Wayland GL path, and the
  # Intel/XWayland workaround fails after a reboot (GLX BadConfig), so use
  # the NVIDIA launcher. See modules/desktop.nix.
  xdg.desktopEntries.zapfast = {
    name = "ZapFast";
    genericName = "WhatsApp Client";
    comment = "A native WhatsApp client";
    exec = "zapfast-nvidia %U";
    icon = "zapfast";
    terminal = false;
    categories = [
      "Network"
      "InstantMessaging"
      "Chat"
    ];
    mimeType = [
      "x-scheme-handler/whatsapp"
      "x-scheme-handler/wa"
    ];
    settings.StartupWMClass = "zapfast";
  };

  # nixpkgs-unstable (27.05) with home-manager master: the release check only
  # compares version strings and would warn spuriously.
  home.enableNixpkgsReleaseCheck = false;

  # GNOME apps (Text Editor, Notes) store preferences in dconf, not in a file
  # under ~/.config. Declare them here so they are tracked in this repo.
  # GUI changes can be inspected with `dconf dump /org/gnome/<App>/` and then
  # added below.
  dconf.settings = {
    "org/gnome/TextEditor" = {
      restore-session = false;
    };
  };

  # Goverlay writes here; edits land in ~/nixos-btw/home/apps/MangoHud.
  xdg.configFile."MangoHud".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/MangoHud";

  # Niri config (Noctalia autostart + keybinds).
  xdg.configFile."niri".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/niri";

  # Noctalia hand-written config. Keep it as a single file so extra generated
  # fragments (plugin sources) can live next to it.
  xdg.configFile."noctalia/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/config.toml";

  # Plugin state lives in this repo, so a plugin installed from the Noctalia
  # GUI survives a reinstall without touching Nix. Noctalia writes straight
  # into these files/symlinks.
  xdg.stateFile."noctalia/settings.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/settings.toml";
  xdg.stateFile."noctalia/plugins/materialized".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/noctalia/state/plugins/materialized";

  xdg.configFile."noctalia/90-plugins.toml".text = ''
    [plugins]
    auto_update = "none"

    # Baseline only: the runtime state above normally decides. Kept so a
    # reset of the GUI state falls back to a sane set.
    enabled = [
        "avivbintangaringga/nix-monitor",
        "tmelik/system-monitor",
        "kenn/keybind-cheatsheet",
    ]

    # Browsable catalog, cloned on demand when you open "Browse store".
    [[plugins.source]]
    name = "official"
    kind = "git"
    location = "https://github.com/noctalia-dev/official-plugins"
    enabled = true

    [[plugins.source]]
    name = "community"
    kind = "git"
    location = "https://github.com/noctalia-dev/community-plugins"
    enabled = true

    # Nix Monitor: make the panel's Update button run our flake update
    # instead of doing nothing (update_command defaults to empty).
    [plugin_settings."avivbintangaringga/nix-monitor"]
    branch = "nixos-26.11"
    update_command = 'cd ~/nixos-btw && nix flake update nixpkgs && bash ~/nixos-btw/activate.sh'

    # Keybind cheatsheet: force the niri parser and show what each key does.
    [plugin_settings."kenn/keybind-cheatsheet"]
    niri_config = "/home/zhafrisbs/nixos-btw/home/apps/niri/config.kdl"
    compositor = "niri"
    columns = 2
    merge_sequential = true
    show_actions = true
    show_undescribed = true
  '';

  # CachyOS app configs. Noctalia's theme templates write into these dirs
  # (kitty theme, btop theme, GTK css, Qt colors), so keep them in the repo.
  xdg.configFile."kitty".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/kitty";
  xdg.configFile."btop".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/btop";
  xdg.configFile."gtk-3.0".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/gtk-3.0";
  xdg.configFile."gtk-4.0".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/gtk-4.0";
  xdg.configFile."qt6ct".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/qt6ct";
  xdg.configFile."xsettingsd".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/xsettingsd";

  # ONLYOFFICE settings (system title bar, etc.). The whole config dir is
  # symlinked so the app's own writes stay in the repo.
  xdg.configFile."onlyoffice".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/apps/onlyoffice";

  # Root-level config files from CachyOS (KDE apps, default MIME apps).
  xdg.configFile."dolphinrc".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/config/dolphinrc";
  xdg.configFile."kdeglobals".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/config/kdeglobals";
  xdg.configFile."mimeapps.list".source =
    config.lib.file.mkOutOfStoreSymlink "${repo}/home/config/mimeapps.list";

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
