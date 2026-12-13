# Session-level desktop defaults shared by Wayland and XWayland.
#
# Stylix already sets home.pointerCursor's package/name/size from
# modules/theming.nix; only the XWayland backend config is added here.
{...}: {
  home.pointerCursor.x11.enable = true;

  # libadwaita apps (GNOME Notes, GNOME Text Editor) ignore the gtk-theme
  # setting and follow only the settings portal, which this session does not
  # run. Until xdg-desktop-portal is enabled, force the dark scheme.
  home.sessionVariables.ADW_DEBUG_COLOR_SCHEME = "prefer-dark";
}
