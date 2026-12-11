# Session-wide environment and stable wallpaper path.
{
  # Niri used to pull this in. Keep portals on for Umbriel and Flatpak while
  # the Niri session is disabled.
  xdg.portal.enable = true;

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
