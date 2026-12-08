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
      # Niri 26.04 lacks the foreign-toplevel image-capture protocol, so use
      # Niri's native window capture and open it in Noctalia's editor.
      "Shift+Print" = {
        title = "Screenshot window";
        action = ''spawn-sh "window-shot"'';
      };
    };
  }
]
