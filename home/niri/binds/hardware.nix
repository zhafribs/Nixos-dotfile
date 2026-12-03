# Niri keybinds: hardware
{...}: [
  {
    name = "Hardware keys";
    binds = {
      "XF86AudioLowerVolume" = {
        title = "Volume down";
        action = ''spawn-sh "noctalia msg volume-down"'';
        opts = "allow-when-locked=true";
      };
      "XF86AudioMute" = {
        title = "Mute";
        action = ''spawn-sh "noctalia msg volume-mute"'';
        opts = "allow-when-locked=true";
      };
      "XF86AudioRaiseVolume" = {
        title = "Volume up";
        action = ''spawn-sh "noctalia msg volume-up"'';
        opts = "allow-when-locked=true";
      };
      "XF86Calculator" = {
        title = "Calculator";
        action = ''spawn "gnome-calculator"'';
      };
      "XF86MonBrightnessDown" = {
        title = "Brightness down";
        action = ''spawn-sh "noctalia msg brightness-down"'';
        opts = "allow-when-locked=true";
      };
      "XF86MonBrightnessUp" = {
        title = "Brightness up";
        action = ''spawn-sh "noctalia msg brightness-up"'';
        opts = "allow-when-locked=true";
      };
    };
  }
]
