# Niri keybinds: system
{...}: [
  {
    name = "System";
    binds = {
      "Mod+Shift+S" = {
        title = "Lock and suspend";
        action = ''spawn-sh "noctalia msg session lock-and-suspend"'';
      };
      "Mod+Shift+H" = {
        title = "Hibernate";
        action = ''spawn "systemctl" "hibernate"'';
      };
      "Ctrl+Alt+Delete" = {
        title = "Quit niri";
        action = "quit";
      };
    };
  }
]
