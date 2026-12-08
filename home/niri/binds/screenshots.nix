# Niri keybinds: screenshots
#
# Use Noctalia's capture UI (the CachyOS Hyprland/Noctalia flow): region
# overlay, then its annotation editor, then copy/save. Niri's native
# `screenshot` actions bypass that, so they are not used here.
{...}: [
  {
    name = "Screenshots";
    binds = {
      "Print" = {
        title = "Screenshot region";
        action = ''spawn-sh "noctalia msg screenshot-region"'';
      };
      "Mod+Print" = {
        title = "Screenshot screen";
        action = ''spawn-sh "noctalia msg screenshot-fullscreen"'';
      };
      # Shift rather than Alt/Ctrl. Note: Noctalia window capture still needs
      # ext_foreign_toplevel_image_capture_source_v1, which Niri 26.04 does
      # not advertise, so this may remain a no-op until Niri supports it.
      "Shift+Print" = {
        title = "Screenshot window";
        action = ''spawn-sh "noctalia msg screenshot-window"'';
      };
    };
  }
]
