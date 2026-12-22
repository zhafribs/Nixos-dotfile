# Niri keybinds: system
{...}: [
  {
    name = "System";
    binds = {
      "Mod+Shift+P" = {
        title = "Power off monitors";
        action = "power-off-monitors";
      };
      "Mod+Shift+Ctrl+P" = {
        title = "Power on monitors";
        action = "power-on-monitors";
      };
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
