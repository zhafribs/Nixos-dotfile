# Session-level desktop defaults shared by Wayland and XWayland.
#
# Stylix already sets home.pointerCursor's package/name/size from
# modules/theming.nix; only the XWayland backend config is added here.
{...}: {
  home.pointerCursor.x11.enable = true;
}
