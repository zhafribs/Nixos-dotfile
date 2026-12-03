# Niri keybinds: applications
{...}: [
  {
    name = "Applications";
    binds = {
      "Mod+B" = {
        title = "Firefox";
        action = ''spawn "firefox"'';
      };
      "Mod+C" = {
        title = "Calculator";
        action = ''spawn "gnome-calculator"'';
      };
      "Mod+E" = {
        title = "Dolphin";
        action = ''spawn "dolphin"'';
      };
      "Mod+N" = {
        title = "Notes";
        action = ''spawn "bijiben"'';
      };
      "Mod+P" = {
        title = "Color picker";
        action = ''spawn "hyprpicker" "-a" "-n"'';
      };
      "Mod+T" = {
        title = "Terminal";
        action = ''spawn "kitty"'';
      };
      "Mod+Y" = {
        title = "Text editor";
        action = ''spawn "gnome-text-editor" "--new-window"'';
      };
      "Ctrl+Shift+Escape" = {
        title = "btop";
        action = ''spawn-sh "kitty -e btop"'';
      };
    };
  }
]
