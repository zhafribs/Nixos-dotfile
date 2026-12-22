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
        title = "Luciole";
        action = ''spawn "luciole"'';
      };
      "Mod+N" = {
        title = "Notes";
        action = ''spawn "bijiben"'';
      };
      "Mod+Shift+Z" = {
        title = "Niri settings";
        action = ''spawn "niri-settings"'';
      };
      "Mod+T" = {
        title = "Terminal";
        action = ''spawn "kitty"'';
      };
      "Mod+Y" = {
        title = "Text editor";
        action = ''spawn "gnome-text-editor" "--new-window"'';
      };
      "Mod+Ctrl+S" = {
        title = "Steam";
        action = ''spawn "steam"'';
      };
      "Ctrl+Shift+Escape" = {
        title = "btop";
        action = ''spawn-sh "kitty -e btop"'';
      };
    };
  }
]
