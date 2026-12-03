# Niri keybinds: noctalia
{...}: [
  {
    name = "Noctalia";
    binds = {
      "Mod+V" = {
        title = "Clipboard";
        action = ''spawn-sh "noctalia msg panel-toggle clipboard"'';
      };
      "Mod+X" = {
        title = "Control center";
        action = ''spawn-sh "noctalia msg panel-toggle control-center"'';
      };
      "Mod+Z" = {
        title = "Noctalia settings";
        action = ''spawn-sh "noctalia msg settings-toggle"'';
      };
      "Mod+Space" = {
        title = "Launcher";
        action = ''spawn-sh "noctalia msg panel-toggle launcher"'';
      };
      "Mod+Tab" = {
        title = "Window switcher";
        action = ''spawn-sh "noctalia msg window-switcher hold"'';
      };
      "Mod+Shift+A" = {
        title = "Notifications";
        action = ''spawn-sh "noctalia msg panel-toggle control-center notifications"'';
      };
      "Mod+Shift+L" = {
        title = "Lock screen";
        action = ''spawn-sh "noctalia msg session lock"'';
      };
      "Mod+Shift+Q" = {
        title = "Session menu";
        action = ''spawn-sh "noctalia msg panel-toggle session"'';
      };
      "Mod+Shift+W" = {
        title = "Wallpaper";
        action = ''spawn-sh "noctalia msg panel-toggle wallpaper"'';
      };
      "Mod+Shift+Slash" = {
        title = "Keybind cheatsheet";
        action = ''spawn-sh "noctalia msg panel-toggle kenn/keybind-cheatsheet:cheatsheet"'';
      };
      "Mod+Alt+Period" = {
        title = "Emoji picker";
        action = ''spawn-sh "noctalia msg panel-toggle launcher /emo"'';
      };
      "Alt+Tab" = {
        title = "Window switcher";
        action = ''spawn-sh "noctalia msg window-switcher hold"'';
      };
      "Alt+Shift+Tab" = {
        title = "Window switcher (reverse)";
        action = ''spawn-sh "noctalia msg window-switcher hold reverse"'';
      };
    };
  }
]
