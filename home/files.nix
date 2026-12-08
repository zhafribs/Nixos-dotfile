# App config symlinks kept in the repo, so GUI edits survive rebuilds.
{
  config,
  lib,
  pkgs,
  ...
}: let
  repo = "${config.home.homeDirectory}/nixos-btw";
  msOfficeFonts = pkgs.callPackage ../pkgs/ms-office-fonts {};
  # OnlyOffice has its own font scanner that ignores the NixOS system font
  # path; it only reads ~/.local/share/fonts and /usr/share/fonts.
  officeFontFiles = lib.filter (lib.hasSuffix ".ttf") (
    builtins.attrNames (builtins.readDir ../pkgs/ms-office-fonts)
  );
in {
  home.file = lib.listToAttrs (
    map (f: {
      name = ".local/share/fonts/${f}";
      value.source = "${msOfficeFonts}/share/fonts/truetype/${f}";
    })
    officeFontFiles
  );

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
