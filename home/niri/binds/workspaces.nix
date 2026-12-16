# Niri keybinds: workspaces
{...}: [
  {
    name = "Workspaces";
    binds = {
      "Mod+Shift+1" = {
        title = "Workspace 1";
        action = "focus-workspace 1";
      };
      "Mod+Shift+2" = {
        title = "Workspace 2";
        action = "focus-workspace 2";
      };
      "Mod+Shift+3" = {
        title = "Workspace 3";
        action = "focus-workspace 3";
      };
      "Mod+Shift+4" = {
        title = "Workspace 4";
        action = "focus-workspace 4";
      };
      "Mod+Shift+5" = {
        title = "Workspace 5";
        action = "focus-workspace 5";
      };
      "Mod+Shift+6" = {
        title = "Workspace 6";
        action = "focus-workspace 6";
      };
      "Mod+Shift+7" = {
        title = "Workspace 7";
        action = "focus-workspace 7";
      };
      "Mod+Shift+8" = {
        title = "Workspace 8";
        action = "focus-workspace 8";
      };
      "Mod+Shift+9" = {
        title = "Workspace 9";
        action = "focus-workspace 9";
      };
      "Mod+O" = {
        title = "Overview";
        action = "toggle-overview";
        opts = "repeat=false";
      };
      "Mod+Ctrl+D" = {
        title = "Discord";
        action = ''spawn "discord"'';
      };

      # Shift is the workspace layer; Alt moves a window to a workspace.
      "Mod+Shift+Up" = {
        title = "Previous workspace";
        action = "focus-workspace-up";
      };
      "Mod+Shift+WheelScrollUp" = {
        title = "Previous workspace";
        action = "focus-workspace-up";
      };
      "Mod+Shift+Down" = {
        title = "Next workspace";
        action = "focus-workspace-down";
      };
      "Mod+Shift+WheelScrollDown" = {
        title = "Next workspace";
        action = "focus-workspace-down";
      };
      "Mod+Shift+Tab" = {
        title = "Previous workspace";
        action = "focus-workspace-previous";
      };
      "Mod+Shift+Alt+Up" = {
        title = "Move window to previous workspace";
        action = "move-window-to-workspace-up";
      };
      "Mod+Shift+Alt+WheelScrollUp" = {
        title = "Move window to previous workspace";
        action = "move-window-to-workspace-up";
      };
      "Mod+Shift+Alt+Down" = {
        title = "Move window to next workspace";
        action = "move-window-to-workspace-down";
      };
      "Mod+Shift+Alt+WheelScrollDown" = {
        title = "Move window to next workspace";
        action = "move-window-to-workspace-down";
      };
      "Mod+Shift+Page_Up" = {
        title = "Move column to previous workspace";
        action = "move-column-to-workspace-up";
      };
      "Mod+Shift+Page_Down" = {
        title = "Move column to next workspace";
        action = "move-column-to-workspace-down";
      };
      "Mod+Shift+Ctrl+WheelScrollUp" = {
        title = "Move column to previous workspace";
        action = "move-column-to-workspace-up";
      };
      "Mod+Shift+Ctrl+WheelScrollDown" = {
        title = "Move column to next workspace";
        action = "move-column-to-workspace-down";
      };
      "Mod+Ctrl+Shift+Up" = {
        title = "Move workspace up";
        action = "move-workspace-up";
      };
      "Mod+Ctrl+Shift+Down" = {
        title = "Move workspace down";
        action = "move-workspace-down";
      };
      "Mod+Ctrl+Shift+Alt+WheelScrollUp" = {
        title = "Move workspace up";
        action = "move-workspace-up";
      };
      "Mod+Ctrl+Shift+Alt+WheelScrollDown" = {
        title = "Move workspace down";
        action = "move-workspace-down";
      };

      "Mod+Shift+Alt+1" = {
        title = "Move window to workspace 1";
        action = "move-window-to-workspace 1";
      };
      "Mod+Shift+Alt+2" = {
        title = "Move window to workspace 2";
        action = "move-window-to-workspace 2";
      };
      "Mod+Shift+Alt+3" = {
        title = "Move window to workspace 3";
        action = "move-window-to-workspace 3";
      };
      "Mod+Shift+Alt+4" = {
        title = "Move window to workspace 4";
        action = "move-window-to-workspace 4";
      };
      "Mod+Shift+Alt+5" = {
        title = "Move window to workspace 5";
        action = "move-window-to-workspace 5";
      };
      "Mod+Shift+Alt+6" = {
        title = "Move window to workspace 6";
        action = "move-window-to-workspace 6";
      };
      "Mod+Shift+Alt+7" = {
        title = "Move window to workspace 7";
        action = "move-window-to-workspace 7";
      };
      "Mod+Shift+Alt+8" = {
        title = "Move window to workspace 8";
        action = "move-window-to-workspace 8";
      };
      "Mod+Shift+Alt+9" = {
        title = "Move window to workspace 9";
        action = "move-window-to-workspace 9";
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
    };
  }
]
