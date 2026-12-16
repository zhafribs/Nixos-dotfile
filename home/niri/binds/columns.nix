# Niri keybinds: columns
{...}: [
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
      "Mod+Shift+R" = {
        title = "Cycle column width back";
        action = "switch-preset-column-width-back";
      };
      "Mod+Equal" = {
        title = "Widen column";
        action = ''set-column-width "+10%"'';
      };
      "Mod+Minus" = {
        title = "Narrow column";
        action = ''set-column-width "-10%"'';
      };
      "Mod+Left" = {
        title = "Focus column left";
        action = "focus-column-left";
      };
      "Mod+Right" = {
        title = "Focus column right";
        action = "focus-column-right";
      };
      "Mod+WheelScrollUp" = {
        title = "Focus column left";
        action = "focus-column-left";
      };
      "Mod+WheelScrollDown" = {
        title = "Focus column right";
        action = "focus-column-right";
      };
      "Mod+Home" = {
        title = "Focus first column";
        action = "focus-column-first";
      };
      "Mod+End" = {
        title = "Focus last column";
        action = "focus-column-last";
      };
      "Mod+Ctrl+Left" = {
        title = "Move column left";
        action = "move-column-left";
      };
      "Mod+Ctrl+Right" = {
        title = "Move column right";
        action = "move-column-right";
      };
      "Mod+Ctrl+WheelScrollUp" = {
        title = "Move column left";
        action = "move-column-left";
      };
      "Mod+Ctrl+WheelScrollDown" = {
        title = "Move column right";
        action = "move-column-right";
      };
      "Mod+Ctrl+Home" = {
        title = "Move column to first";
        action = "move-column-to-first";
      };
      "Mod+Ctrl+End" = {
        title = "Move column to last";
        action = "move-column-to-last";
      };
      "Mod+Ctrl+Alt+Left" = {
        title = "Consume or expel left";
        action = "consume-or-expel-window-left";
      };
      "Mod+Ctrl+Alt+Right" = {
        title = "Consume or expel right";
        action = "consume-or-expel-window-right";
      };
      "Mod+Ctrl+Alt+WheelScrollUp" = {
        title = "Consume or expel left";
        action = "consume-or-expel-window-left";
      };
      "Mod+Ctrl+Alt+WheelScrollDown" = {
        title = "Consume or expel right";
        action = "consume-or-expel-window-right";
      };
      "Mod+Alt+BracketLeft" = {
        title = "Swap window left";
        action = "swap-window-left";
      };
      "Mod+Alt+BracketRight" = {
        title = "Swap window right";
        action = "swap-window-right";
      };
      "Mod+G" = {
        title = "Toggle tabbed column";
        action = "toggle-column-tabbed-display";
      };
      # Niri has no separate tab actions: tabs are windows in a column, so
      # focus/move-window-up/down handle tabs in a tabbed column.
      "Mod+Alt+Left" = {
        title = "Focus previous tab";
        action = "focus-window-up";
      };
      "Mod+Alt+Right" = {
        title = "Focus next tab";
        action = "focus-window-down";
      };
      "Mod+Alt+WheelScrollUp" = {
        title = "Focus previous tab";
        action = "focus-window-up";
      };
      "Mod+Alt+WheelScrollDown" = {
        title = "Focus next tab";
        action = "focus-window-down";
      };
      "Mod+Ctrl+Alt+BracketLeft" = {
        title = "Move tab previous";
        action = "move-window-up";
      };
      "Mod+Ctrl+Alt+BracketRight" = {
        title = "Move tab next";
        action = "move-window-down";
      };
    };
  }
]
