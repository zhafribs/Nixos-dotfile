# Shared portal and XWayland plumbing for the Wayland compositors.
{pkgs, ...}: {
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [pkgs.luciole];

  # Steam and most games need XWayland under both Umbriel and Niri.
  programs.xwayland.enable = true;
}
