# Session-wide environment and stable wallpaper path.
{
  # XDG portals are configured in modules/compositors/common.nix.

  # Expose the wallpaper stored in this repo at a stable path.
  environment.etc."wallpapers/current.jpg".source = ../../home/apps/noctalia/wallpapers/current.jpg;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
    XCURSOR_PATH = ["/run/current-system/sw/share/icons"];
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_QPA_PLATFORMTHEME = "qt6ct";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    BROWSER = "firefox";
    TERM = "xterm-kitty";
  };
}
