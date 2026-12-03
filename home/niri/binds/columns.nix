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
]
