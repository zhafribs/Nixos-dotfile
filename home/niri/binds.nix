# Keybinds as data. `action` is the bare KDL action body; `opts` is appended
# after the key (e.g. repeat=false). Rendered into a `binds { ... }` block.
{lib}: let
  sections = [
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

    {
      name = "Windows";
      binds = {
        "Mod+Q" = {
          title = "Close window";
          action = "close-window";
        };
        "Mod+Down" = {
          title = "Focus window down";
          action = "focus-window-down";
        };
        "Mod+Up" = {
          title = "Focus window up";
          action = "focus-window-up";
        };
        "Mod+Shift+F" = {
          title = "Fullscreen";
          action = "fullscreen-window";
        };
        "Mod+Shift+V" = {
          title = "Toggle floating";
          action = "toggle-window-floating";
        };
        "Mod+Ctrl+Down" = {
          title = "Move window down";
          action = "move-window-down";
        };
        "Mod+Ctrl+Up" = {
          title = "Move window up";
          action = "move-window-up";
        };
      };
    }

    {
      name = "Columns";
      binds = {
        "Mod+F" = {
          title = "Maximize column";
          action = "maximize-column";
        };
        "Mod+R" = {
          title = "Cycle column width";
          action = "switch-preset-column-width";
        };
        "Mod+BracketLeft" = {
          title = "Consume or expel left";
          action = "consume-or-expel-window-left";
        };
        "Mod+BracketRight" = {
          title = "Consume or expel right";
          action = "consume-or-expel-window-right";
        };
        "Mod+Comma" = {
          title = "Consume into column";
          action = "consume-window-into-column";
        };
        "Mod+Equal" = {
          title = "Widen column";
          action = ''set-column-width "+10%"'';
        };
        "Mod+Left" = {
          title = "Focus column left";
          action = "focus-column-left";
        };
        "Mod+Minus" = {
          title = "Narrow column";
          action = ''set-column-width "-10%"'';
        };
        "Mod+Period" = {
          title = "Expel from column";
          action = "expel-window-from-column";
        };
        "Mod+Right" = {
          title = "Focus column right";
          action = "focus-column-right";
        };
        "Mod+WheelScrollDown" = {
          title = "Focus column right";
          action = "focus-column-right";
        };
        "Mod+WheelScrollUp" = {
          title = "Focus column left";
          action = "focus-column-left";
        };
        "Mod+Shift+R" = {
          title = "Cycle column width back";
          action = "switch-preset-column-width-back";
        };
        "Mod+Ctrl+Left" = {
          title = "Move column left";
          action = "move-column-left";
        };
        "Mod+Ctrl+Right" = {
          title = "Move column right";
          action = "move-column-right";
        };
        "Mod+Ctrl+WheelScrollDown" = {
          title = "Move column right";
          action = "move-column-right";
        };
        "Mod+Ctrl+WheelScrollUp" = {
          title = "Move column left";
          action = "move-column-left";
        };
        "Mod+G" = {
          title = "Toggle tabbed column";
          action = "toggle-column-tabbed-display";
        };
      };
    }

    {
      name = "Workspaces";
      binds = {
        "Mod+1" = {
          title = "Workspace 1";
          action = "focus-workspace 1";
        };
        "Mod+2" = {
          title = "Workspace 2";
          action = "focus-workspace 2";
        };
        "Mod+3" = {
          title = "Workspace 3";
          action = "focus-workspace 3";
        };
        "Mod+4" = {
          title = "Workspace 4";
          action = "focus-workspace 4";
        };
        "Mod+5" = {
          title = "Workspace 5";
          action = "focus-workspace 5";
        };
        "Mod+6" = {
          title = "Workspace 6";
          action = "focus-workspace 6";
        };
        "Mod+7" = {
          title = "Workspace 7";
          action = "focus-workspace 7";
        };
        "Mod+8" = {
          title = "Workspace 8";
          action = "focus-workspace 8";
        };
        "Mod+9" = {
          title = "Workspace 9";
          action = "focus-workspace 9";
        };
        "Mod+O" = {
          title = "Overview";
          action = "toggle-overview";
          opts = "repeat=false";
        };
        "Mod+U" = {
          title = "Workspace down";
          action = "focus-workspace-down";
        };
        "Mod+Page_Down" = {
          title = "Workspace down";
          action = "focus-workspace-down";
        };
        "Mod+Page_Up" = {
          title = "Workspace up";
          action = "focus-workspace-up";
        };
        "Mod+Ctrl+D" = {
          title = "Discord";
          action = ''spawn "discord"'';
        };
        "Mod+Shift+1" = {
          title = "Move window to workspace 1";
          action = "move-window-to-workspace 1";
        };
        "Mod+Shift+2" = {
          title = "Move window to workspace 2";
          action = "move-window-to-workspace 2";
        };
        "Mod+Shift+3" = {
          title = "Move window to workspace 3";
          action = "move-window-to-workspace 3";
        };
        "Mod+Shift+4" = {
          title = "Move window to workspace 4";
          action = "move-window-to-workspace 4";
        };
        "Mod+Shift+5" = {
          title = "Move window to workspace 5";
          action = "move-window-to-workspace 5";
        };
        "Mod+Shift+6" = {
          title = "Move window to workspace 6";
          action = "move-window-to-workspace 6";
        };
        "Mod+Shift+7" = {
          title = "Move window to workspace 7";
          action = "move-window-to-workspace 7";
        };
        "Mod+Shift+8" = {
          title = "Move window to workspace 8";
          action = "move-window-to-workspace 8";
        };
        "Mod+Shift+9" = {
          title = "Move window to workspace 9";
          action = "move-window-to-workspace 9";
        };
        "Mod+Shift+Down" = {
          title = "Move window to workspace down";
          action = "move-window-to-workspace-down";
        };
        "Mod+Shift+Page_Down" = {
          title = "Move workspace down";
          action = "move-workspace-down";
        };
        "Mod+Shift+Page_Up" = {
          title = "Move workspace up";
          action = "move-workspace-up";
        };
        "Mod+Shift+Up" = {
          title = "Move window to workspace up";
          action = "move-window-to-workspace-up";
        };
        "Mod+Shift+WheelScrollDown" = {
          title = "Move window to workspace down";
          action = "move-window-to-workspace-down";
        };
        "Mod+Shift+WheelScrollUp" = {
          title = "Move window to workspace up";
          action = "move-window-to-workspace-up";
        };
        "Mod+Shift+Ctrl+1" = {
          title = "Move column to workspace 1";
          action = "move-column-to-workspace 1";
        };
        "Mod+Shift+Ctrl+2" = {
          title = "Move column to workspace 2";
          action = "move-column-to-workspace 2";
        };
        "Mod+Shift+Ctrl+3" = {
          title = "Move column to workspace 3";
          action = "move-column-to-workspace 3";
        };
        "Mod+Shift+Ctrl+4" = {
          title = "Move column to workspace 4";
          action = "move-column-to-workspace 4";
        };
        "Mod+Shift+Ctrl+5" = {
          title = "Move column to workspace 5";
          action = "move-column-to-workspace 5";
        };
        "Mod+Shift+Ctrl+6" = {
          title = "Move column to workspace 6";
          action = "move-column-to-workspace 6";
        };
        "Mod+Shift+Ctrl+7" = {
          title = "Move column to workspace 7";
          action = "move-column-to-workspace 7";
        };
        "Mod+Shift+Ctrl+8" = {
          title = "Move column to workspace 8";
          action = "move-column-to-workspace 8";
        };
        "Mod+Shift+Ctrl+9" = {
          title = "Move column to workspace 9";
          action = "move-column-to-workspace 9";
        };
        "Mod+Shift+Ctrl+Down" = {
          title = "Move column to workspace down";
          action = "move-column-to-workspace-down";
        };
        "Mod+Shift+Ctrl+Up" = {
          title = "Move column to workspace up";
          action = "move-column-to-workspace-up";
        };
        "Mod+Shift+Ctrl+WheelScrollDown" = {
          title = "Move column to workspace down";
          action = "move-column-to-workspace-down";
        };
        "Mod+Shift+Ctrl+WheelScrollUp" = {
          title = "Move column to workspace up";
          action = "move-column-to-workspace-up";
        };
      };
    }

    {
      name = "Screenshots";
      binds = {
        "Ctrl+Print" = {
          title = "Screenshot screen";
          action = "screenshot-screen";
        };
        "Alt+Print" = {
          title = "Screenshot window";
          action = "screenshot-window";
        };
        "Print" = {
          title = "Screenshot region";
          action = "screenshot";
        };
      };
    }

    {
      name = "Tools";
      binds = {
        "Mod+Shift+O" = {
          title = "OCR region to clipboard";
          action = ''spawn-sh "ocr-grab"'';
        };
        "Mod+Shift+G" = {
          title = "Scan QR code";
          action = ''spawn-sh "qr-scan"'';
        };
        "Mod+Shift+C" = {
          title = "Pick colour";
          action = ''spawn-sh "color-pick"'';
        };
        "Mod+Shift+M" = {
          title = "Recognise playing music";
          action = ''spawn-sh "songrec-grab"'';
        };
      };
    }

    {
      name = "System";
      binds = {
        "Mod+Shift+E" = {
          title = "Quit niri";
          action = "quit";
        };
        "Mod+Shift+P" = {
          title = "Power off monitors";
          action = "power-off-monitors";
        };
        "Ctrl+Alt+Delete" = {
          title = "Quit niri";
          action = "quit";
        };
      };
    }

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

    {
      name = "Other";
      binds = {
        "Mod+Alt+V" = {
          title = "Toggle floating/tiling focus";
          action = "switch-focus-between-floating-and-tiling";
        };
      };
    }
  ];

  renderBind = key: b: "    ${key}${lib.optionalString (b ? opts) " ${b.opts}"} hotkey-overlay-title=\"${b.title}\" { ${b.action}; }";

  renderSection = s:
    "    // #\"${s.name}\"\n"
    + lib.concatStringsSep "\n" (lib.mapAttrsToList renderBind s.binds);
in ''
  binds {
  ${lib.concatStringsSep "\n\n" (map renderSection sections)}
  }
''
