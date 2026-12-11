# Umbriel keybinds: current map and free slots

Working reference for the Niri keymap and the Umbriel port (2026-12-11).

- **Niri key/action**: what you use today in `home/niri/binds/`.
- **Umbriel key**: what is bound in `home/apps/umbriel/config.toml`.
- **—** means no binding. Fill the **Your key** column in the second table
  under `[keybinds]` in `home/apps/umbriel/config.toml`.
- After editing, check it with `umbriel config validate` (the live
  `~/.config/umbriel/config.toml` is the repo symlink).

`Mod` is Super. Niri `WheelScroll` is Umbriel `Wheel`.

## Current keymap

| Group | Niri key | Niri action | Umbriel key | Umbriel action | Notes |
|---|---|---|---|---|---|
| Applications | `Mod+B` | Firefox | `Mod+B` | `spawn firefox` |  |
| Applications | `Mod+C` | Calculator | `Mod+C`, `XF86Calculator` | `spawn gnome-calculator` |  |
| Applications | `Mod+E` | Luciole | `Mod+E` | `spawn luciole` |  |
| Applications | `Mod+N` | Notes | `Mod+N` | `spawn bijiben` |  |
| Applications | `Mod+P` | Color picker | `Mod+P` | `spawn hyprpicker -a -n` |  |
| Applications | `Mod+T` | Terminal | `Mod+T` | `spawn kitty` |  |
| Applications | `Mod+Y` | Text editor | `Mod+Y` | `spawn gnome-text-editor --new-window` |  |
| Applications | `Ctrl+Shift+Escape` | btop | `Ctrl+Shift+Escape` | `spawn kitty -e btop` |  |
| Columns | `Mod+F` | Maximize column | `Mod+F` | `window-toggle-maximize-to-edges` |  |
| Columns | `Mod+R` | Cycle column width | `Mod+R` | `window-cycle-primary-extent` |  |
| Columns | `Mod+BracketLeft` | Consume or expel left | `Mod+BracketLeft` | `window-consume-or-expel-left` |  |
| Columns | `Mod+BracketRight` | Consume or expel right | `Mod+BracketRight`, `Mod+Period` | `window-consume-or-expel-right` |  |
| Columns | `Mod+Comma` | Consume into column | `Mod+Comma` | `window-consume-left` |  |
| Columns | `Mod+Equal` | Widen column | `Mod+Equal` | `window-modify-primary-extent +0.1` |  |
| Columns | `Mod+Left` | Focus column left | `Mod+Left`, `Mod+WheelUp` | `window-focus-left` |  |
| Columns | `Mod+Minus` | Narrow column | `Mod+Minus` | `window-modify-primary-extent -0.1` |  |
| Columns | `Mod+Period` | Expel from column | `Mod+BracketRight`, `Mod+Period` | `window-consume-or-expel-right` |  |
| Columns | `Mod+Right` | Focus column right | `Mod+Right`, `Mod+WheelDown` | `window-focus-right` |  |
| Columns | `Mod+WheelScrollDown` | Focus column right | `Mod+Right`, `Mod+WheelDown` | `window-focus-right` |  |
| Columns | `Mod+WheelScrollUp` | Focus column left | `Mod+Left`, `Mod+WheelUp` | `window-focus-left` |  |
| Columns | `Mod+Shift+R` | Cycle column width back | `Mod+Shift+R` | `window-cycle-primary-extent-back` |  |
| Columns | `Mod+Ctrl+Left` | Move column left | `Mod+Ctrl+Left`, `Mod+Ctrl+WheelUp` | `column-move-left` |  |
| Columns | `Mod+Ctrl+Right` | Move column right | `Mod+Ctrl+Right`, `Mod+Ctrl+WheelDown` | `column-move-right` |  |
| Columns | `Mod+Ctrl+WheelScrollDown` | Move column right | `Mod+Ctrl+Right`, `Mod+Ctrl+WheelDown` | `column-move-right` |  |
| Columns | `Mod+Ctrl+WheelScrollUp` | Move column left | `Mod+Ctrl+Left`, `Mod+Ctrl+WheelUp` | `column-move-left` |  |
| Columns | `Mod+G` | Toggle tabbed column | `Mod+G` | `column-toggle-tabbed` |  |
| Hardware | `XF86AudioLowerVolume` | Volume down | `XF86AudioLowerVolume` | `spawn noctalia msg volume-down` |  |
| Hardware | `XF86AudioMute` | Mute | `XF86AudioMute` | `spawn noctalia msg volume-mute` |  |
| Hardware | `XF86AudioRaiseVolume` | Volume up | `XF86AudioRaiseVolume` | `spawn noctalia msg volume-up` |  |
| Hardware | `XF86Calculator` | Calculator | `Mod+C`, `XF86Calculator` | `spawn gnome-calculator` |  |
| Hardware | `XF86MonBrightnessDown` | Brightness down | `XF86MonBrightnessDown` | `spawn noctalia msg brightness-down` |  |
| Hardware | `XF86MonBrightnessUp` | Brightness up | `XF86MonBrightnessUp` | `spawn noctalia msg brightness-up` |  |
| Noctalia | `Mod+V` | Clipboard | `Mod+V` | `spawn noctalia msg panel-toggle clipboard` |  |
| Noctalia | `Mod+X` | Control center | `Mod+X` | `spawn noctalia msg panel-toggle control-center` |  |
| Noctalia | `Mod+Z` | Noctalia settings | `Mod+Z` | `spawn noctalia msg settings-toggle` |  |
| Noctalia | `Mod+Space` | Launcher | `Mod+Space` | `spawn noctalia msg panel-toggle launcher` |  |
| Noctalia | `Mod+Tab` | Window switcher | `Mod+Tab`, `Alt+Tab` | `spawn noctalia msg window-switcher hold` |  |
| Noctalia | `Mod+Shift+A` | Notifications | `Mod+Shift+A` | `spawn noctalia msg panel-toggle control-center notifications` |  |
| Noctalia | `Mod+Shift+L` | Lock screen | `Mod+Shift+L` | `spawn noctalia msg session lock` |  |
| Noctalia | `Mod+Shift+Q` | Session menu | `Mod+Shift+Q` | `spawn noctalia msg panel-toggle session` |  |
| Noctalia | `Mod+Shift+W` | Wallpaper | `Mod+Shift+W` | `spawn noctalia msg panel-toggle wallpaper` |  |
| Noctalia | `Mod+Shift+Slash` | Keybind cheatsheet | `Mod+Shift+Slash` | `spawn noctalia msg panel-toggle kenn/keybind-cheatsheet:cheatsheet` |  |
| Noctalia | `Mod+Alt+Period` | Emoji picker | `Mod+Alt+Period` | `spawn noctalia msg panel-toggle launcher /emo` |  |
| Noctalia | `Alt+Tab` | Window switcher | `Mod+Tab`, `Alt+Tab` | `spawn noctalia msg window-switcher hold` |  |
| Noctalia | `Alt+Shift+Tab` | Window switcher (reverse) | `Alt+Shift+Tab` | `spawn noctalia msg window-switcher hold reverse` |  |
| Other | `Mod+Alt+V` | Toggle floating/tiling focus | `Mod+Alt+V` | `window-focus-switch-floating` |  |
| Screenshots | `Print` | Screenshot region | `Print` | `spawn noctalia msg screenshot-region` |  |
| Screenshots | `Mod+Print` | Screenshot screen | `Mod+Print` | `spawn noctalia msg screenshot-fullscreen` |  |
| Screenshots | `Shift+Print` | Screenshot window | `Shift+Print` | `spawn window-shot` |  |
| System | `Mod+Shift+E` | Quit niri | `Mod+Shift+E`, `Ctrl+Alt+Delete` | `session-quit` |  |
| System | `Mod+Shift+P` | Power off monitors | `Mod+Shift+P` | `dpms-off` |  |
| System | `Ctrl+Alt+Delete` | Quit niri | `Mod+Shift+E`, `Ctrl+Alt+Delete` | `session-quit` |  |
| Tools | `Mod+Shift+O` | OCR region to clipboard | `Mod+Shift+O` | `spawn ocr-grab` |  |
| Tools | `Mod+Shift+G` | Scan QR code | `Mod+Shift+G` | `spawn qr-scan` |  |
| Tools | `Mod+Shift+C` | Pick colour | `Mod+Shift+C` | `spawn color-pick` |  |
| Tools | `Mod+Shift+M` | Recognise playing music | `Mod+Shift+M` | `spawn songrec-grab` |  |
| Voice | `Alt+F4` | Switch mic: Discord / TeamSpeak | `Alt+F4` | `spawn mic-toggle` |  |
| Windows | `Mod+Q` | Close window | `Mod+Q` | `window-close` |  |
| Windows | `Mod+Down` | Focus window down | `Mod+Down` | `window-focus-down` |  |
| Windows | `Mod+Up` | Focus window up | `Mod+Up` | `window-focus-up` |  |
| Windows | `Mod+Shift+F` | Fullscreen | `Mod+Shift+F` | `window-toggle-fullscreen` |  |
| Windows | `Mod+Shift+V` | Toggle floating | `Mod+Shift+V` | `window-toggle-floating` |  |
| Windows | `Mod+Ctrl+Down` | Move window down | `Mod+Ctrl+Down` | `window-move-down` |  |
| Windows | `Mod+Ctrl+Up` | Move window up | `Mod+Ctrl+Up` | `window-move-up` |  |
| Workspaces | `Mod+1` | Workspace 1 | `Mod+1` | `workspace-switch 1` |  |
| Workspaces | `Mod+2` | Workspace 2 | `Mod+2` | `workspace-switch 2` |  |
| Workspaces | `Mod+3` | Workspace 3 | `Mod+3` | `workspace-switch 3` |  |
| Workspaces | `Mod+4` | Workspace 4 | `Mod+4` | `workspace-switch 4` |  |
| Workspaces | `Mod+5` | Workspace 5 | `Mod+5` | `workspace-switch 5` |  |
| Workspaces | `Mod+6` | Workspace 6 | `Mod+6` | `workspace-switch 6` |  |
| Workspaces | `Mod+7` | Workspace 7 | `Mod+7` | `workspace-switch 7` |  |
| Workspaces | `Mod+8` | Workspace 8 | `Mod+8` | `workspace-switch 8` |  |
| Workspaces | `Mod+9` | Workspace 9 | `Mod+9` | `workspace-switch 9` |  |
| Workspaces | `Mod+O` | Overview | `Mod+O` | `overview-toggle` |  |
| Workspaces | `Mod+U` | Workspace down | `Mod+Alt+Down`, `Mod+Alt+WheelDown` | `workspace-next` |  |
| Workspaces | `Mod+Page_Down` | Workspace down | `Mod+Alt+Down`, `Mod+Alt+WheelDown` | `workspace-next` |  |
| Workspaces | `Mod+Page_Up` | Workspace up | `Mod+Alt+Up`, `Mod+Alt+WheelUp` | `workspace-previous` |  |
| Workspaces | `Mod+Ctrl+D` | Discord | `Mod+Ctrl+D` | `spawn discord` |  |
| Workspaces | `Mod+Shift+1` | Move window to workspace 1 | `Mod+Shift+1` | `window-move-to-workspace 1` |  |
| Workspaces | `Mod+Shift+2` | Move window to workspace 2 | `Mod+Shift+2` | `window-move-to-workspace 2` |  |
| Workspaces | `Mod+Shift+3` | Move window to workspace 3 | `Mod+Shift+3` | `window-move-to-workspace 3` |  |
| Workspaces | `Mod+Shift+4` | Move window to workspace 4 | `Mod+Shift+4` | `window-move-to-workspace 4` |  |
| Workspaces | `Mod+Shift+5` | Move window to workspace 5 | `Mod+Shift+5` | `window-move-to-workspace 5` |  |
| Workspaces | `Mod+Shift+6` | Move window to workspace 6 | `Mod+Shift+6` | `window-move-to-workspace 6` |  |
| Workspaces | `Mod+Shift+7` | Move window to workspace 7 | `Mod+Shift+7` | `window-move-to-workspace 7` |  |
| Workspaces | `Mod+Shift+8` | Move window to workspace 8 | `Mod+Shift+8` | `window-move-to-workspace 8` |  |
| Workspaces | `Mod+Shift+9` | Move window to workspace 9 | `Mod+Shift+9` | `window-move-to-workspace 9` |  |
| Workspaces | `Mod+Shift+Down` | Move window to workspace down | `Mod+Shift+Down`, `Mod+Shift+WheelDown` | `window-move-to-workspace-next` |  |
| Workspaces | `Mod+Shift+Page_Down` | Move workspace down | `Mod+Ctrl+Shift+Down`, `Mod+Ctrl+Shift+WheelDown` | `workspace-move-down` |  |
| Workspaces | `Mod+Shift+Page_Up` | Move workspace up | `Mod+Ctrl+Shift+Up`, `Mod+Ctrl+Shift+WheelUp` | `workspace-move-up` |  |
| Workspaces | `Mod+Shift+Up` | Move window to workspace up | `Mod+Shift+Up`, `Mod+Shift+WheelUp` | `window-move-to-workspace-previous` |  |
| Workspaces | `Mod+Shift+WheelScrollDown` | Move window to workspace down | `Mod+Shift+Down`, `Mod+Shift+WheelDown` | `window-move-to-workspace-next` |  |
| Workspaces | `Mod+Shift+WheelScrollUp` | Move window to workspace up | `Mod+Shift+Up`, `Mod+Shift+WheelUp` | `window-move-to-workspace-previous` |  |
| Workspaces | `Mod+Shift+Ctrl+1` | Move column to workspace 1 | `Mod+Shift+Ctrl+1` | `column-move-to-workspace 1` |  |
| Workspaces | `Mod+Shift+Ctrl+2` | Move column to workspace 2 | `Mod+Shift+Ctrl+2` | `column-move-to-workspace 2` |  |
| Workspaces | `Mod+Shift+Ctrl+3` | Move column to workspace 3 | `Mod+Shift+Ctrl+3` | `column-move-to-workspace 3` |  |
| Workspaces | `Mod+Shift+Ctrl+4` | Move column to workspace 4 | `Mod+Shift+Ctrl+4` | `column-move-to-workspace 4` |  |
| Workspaces | `Mod+Shift+Ctrl+5` | Move column to workspace 5 | `Mod+Shift+Ctrl+5` | `column-move-to-workspace 5` |  |
| Workspaces | `Mod+Shift+Ctrl+6` | Move column to workspace 6 | `Mod+Shift+Ctrl+6` | `column-move-to-workspace 6` |  |
| Workspaces | `Mod+Shift+Ctrl+7` | Move column to workspace 7 | `Mod+Shift+Ctrl+7` | `column-move-to-workspace 7` |  |
| Workspaces | `Mod+Shift+Ctrl+8` | Move column to workspace 8 | `Mod+Shift+Ctrl+8` | `column-move-to-workspace 8` |  |
| Workspaces | `Mod+Shift+Ctrl+9` | Move column to workspace 9 | `Mod+Shift+Ctrl+9` | `column-move-to-workspace 9` |  |
| Workspaces | `Mod+Shift+Ctrl+Down` | Move column to workspace down | `Mod+Shift+Page_Down` | `column-move-to-workspace-next` | Niri key now reorders workspaces |
| Workspaces | `Mod+Shift+Ctrl+Up` | Move column to workspace up | `Mod+Shift+Page_Up` | `column-move-to-workspace-previous` | Niri key now reorders workspaces |
| Workspaces | `Mod+Shift+Ctrl+WheelScrollDown` | Move column to workspace down | `Mod+Shift+Page_Down` | `column-move-to-workspace-next` | Niri key now reorders workspaces |
| Workspaces | `Mod+Shift+Ctrl+WheelScrollUp` | Move column to workspace up | `Mod+Shift+Page_Up` | `column-move-to-workspace-previous` | Niri key now reorders workspaces |

## Umbriel-only bindings

These have no Niri counterpart. They cover tab movement, quick back-and-forth, column ends, window force-close/pin, the scratchpad, layout cycling, window swap and centering.

| Umbriel key | Action | What it does |
|---|---|---|
| `Mod+Alt+Left` | `column-focus-tab-previous` | Focus the previous tab in the focused tab group |
| `Mod+Alt+Right` | `column-focus-tab-next` | Focus the next tab in the focused tab group |
| `Mod+Ctrl+Alt+Left` | `column-move-tab-previous` | Move the focused tab one place earlier among its tabs |
| `Mod+Ctrl+Alt+Right` | `column-move-tab-next` | Move the focused tab one place later among its tabs |
| `Mod+grave` | `window-focus-last` | Focus the previously focused window |
| `Mod+Alt+Tab` | `workspace-focus-last` | Focus the previously active workspace |
| `Mod+Home` | `column-focus-first` | Focus the first column in the workspace |
| `Mod+End` | `column-focus-last` | Focus the last column in the workspace |
| `Mod+Shift+Home` | `column-move-to-first` | Move the focused column to the first position |
| `Mod+Shift+End` | `column-move-to-last` | Move the focused column to the last position |
| `Mod+Alt+Q` | `window-kill` | Forcefully close the focused window's client |
| `Mod+Alt+P` | `window-toggle-pinned` | Pin the focused window above other windows |
| `Mod+Alt+S` | `window-toggle-scratchpad` | Move the focused window to or from the scratchpad |
| `Mod+Alt+Space` | `scratchpad-toggle` | Show or hide all scratchpad windows |
| `Mod+Alt+L` | `workspace-set-layout toggle scrolling dwindle master stacking` | Cycle the workspace layout |
| `Mod+Shift+Alt+Left` | `window-swap-left` | Swap with the window to the left |
| `Mod+Shift+Alt+Right` | `window-swap-right` | Swap with the window to the right |
| `Mod+Alt+C` | `window-center` | Center the focused floating window |

## Umbriel actions with no binding

Fill the last column for the ones you want.

| Group | Action | What it does | Niri key today | Your key |
|---|---|---|---|---|
| Screencasting | `screencast-clear` | Pause the screencast and stop following | — |  |
| Screencasting | `screencast-follow-output` | Follow the focused output | — |  |
| Screencasting | `screencast-follow-stop` | Stop following and keep the current target | — |  |
| Screencasting | `screencast-follow-window` | Follow the focused window | — |  |
| Screencasting | `screencast-set-output` | Share the focused output, or the selected output | — |  |
| Screencasting | `screencast-set-window` | Share the focused window, or the selected window | — |  |
| Focus | `column-focus-tab` | Focus a tab of the focused tab group by its position | — |  |
| Focus | `output-focus-down` | Focus the output below | — |  |
| Focus | `output-focus-left` | Focus the output to the left | — |  |
| Focus | `output-focus-next` | Focus the next output, wrapping around | — |  |
| Focus | `output-focus-previous` | Focus the previous output, wrapping around | — |  |
| Focus | `output-focus-right` | Focus the output to the right | — |  |
| Focus | `output-focus-up` | Focus the output above | — |  |
| Focus | `window-focus` | Focus a window, revealing it from a hidden scratchpad | — |  |
| Focus | `window-focus-next` | Focus the next window in layout order | — |  |
| Focus | `window-focus-or-output-down` | Focus down, or the output below at the edge | — |  |
| Focus | `window-focus-or-output-left` | Focus left, or the output left at the edge | — |  |
| Focus | `window-focus-or-output-right` | Focus right, or the output right at the edge | — |  |
| Focus | `window-focus-or-output-up` | Focus up, or the output above at the edge | — |  |
| Focus | `window-focus-or-workspace-down` | Focus down, or the next workspace at the edge | — |  |
| Focus | `window-focus-or-workspace-up` | Focus up, or the previous workspace at the edge | — |  |
| Focus | `window-focus-previous` | Focus the previous window in layout order | — |  |
| Focus | `window-focus-warp` | Focus or reveal a window and warp the cursor to it | — |  |
| Move & size | `column-center` | Center the focused column in the viewport | — |  |
| Move & size | `column-move-to-output-down` | Move the focused column to the output below | — |  |
| Move & size | `column-move-to-output-left` | Move the focused column to the output left | — |  |
| Move & size | `column-move-to-output-right` | Move the focused column to the output right | — |  |
| Move & size | `column-move-to-output-up` | Move the focused column to the output above | — |  |
| Move & size | `layout-master-count-decrease` | Demote the last master window to the stack | — |  |
| Move & size | `layout-master-count-increase` | Promote the first stack window to master | — |  |
| Move & size | `layout-scroll-down` | Scroll the strip toward its end | — |  |
| Move & size | `layout-scroll-drag` | Pan the strip while the bound button is held | — |  |
| Move & size | `layout-scroll-left` | Scroll the strip toward its start | — |  |
| Move & size | `layout-scroll-right` | Scroll the strip toward its end | — |  |
| Move & size | `layout-scroll-up` | Scroll the strip toward its start | — |  |
| Move & size | `layout-toggle-split` | Toggle the focused tile's dwindle split direction | — |  |
| Move & size | `window-clear-region` | Restore the window's normal position and size | — |  |
| Move & size | `window-consume-from-left` | Pull the left column's window into the focused column | — |  |
| Move & size | `window-consume-from-right` | Pull the right column's window into the focused column | — |  |
| Move & size | `window-consume-right` | Stack the focused window into the column right | — |  |
| Move & size | `window-cycle-secondary-extent` | Cycle the focused area's secondary extent through presets | — |  |
| Move & size | `window-cycle-secondary-extent-back` | Cycle the secondary extent presets in reverse | — |  |
| Move & size | `window-modify-height-down` | Resize the focused window from its bottom edge | — |  |
| Move & size | `window-modify-height-up` | Resize the focused window from its top edge | — |  |
| Move & size | `window-modify-secondary-extent` | Change the focused area's secondary extent by a fraction | — |  |
| Move & size | `window-modify-width-left` | Resize the focused column from its left edge | — |  |
| Move & size | `window-modify-width-right` | Resize the focused column from its right edge | — |  |
| Move & size | `window-move-by` | Move the floating window by logical pixels | — |  |
| Move & size | `window-move-left` | Move the focused window left, or a float to the left edge | — |  |
| Move & size | `window-move-or-output-down` | Move down, or the column to the output below | — |  |
| Move & size | `window-move-or-output-left` | Move the column left, or to the output left | — |  |
| Move & size | `window-move-or-output-right` | Move the column right, or to the output right | — |  |
| Move & size | `window-move-or-output-up` | Move up, or the column to the output above | — |  |
| Move & size | `window-move-or-workspace-down` | Move down, or to the next workspace at the edge | — |  |
| Move & size | `window-move-or-workspace-up` | Move up, or to the previous workspace at the edge | — |  |
| Move & size | `window-move-right` | Move the focused window right, or a float to the right edge | — |  |
| Move & size | `window-move-to` | Move the floating window to an anchored position | — |  |
| Move & size | `window-move-to-output-down` | Move the focused window to the output below | — |  |
| Move & size | `window-move-to-output-left` | Move the focused window to the output left | — |  |
| Move & size | `window-move-to-output-next` | Move the focused window to the next output | — |  |
| Move & size | `window-move-to-output-previous` | Move the focused window to the previous output | — |  |
| Move & size | `window-move-to-output-right` | Move the focused window to the output right | — |  |
| Move & size | `window-move-to-output-up` | Move the focused window to the output above | — |  |
| Move & size | `window-set-primary-extent` | Set the focused area's primary extent fraction | — |  |
| Move & size | `window-set-region` | Place the stacking window in a half or quarter | — |  |
| Move & size | `window-set-secondary-extent` | Set the focused area's secondary extent fraction | — |  |
| Move & size | `window-swap-down` | Swap with the window below | — |  |
| Move & size | `window-swap-next` | Swap with the next window in layout order | — |  |
| Move & size | `window-swap-previous` | Swap with the previous window in layout order | — |  |
| Move & size | `window-swap-up` | Swap with the window above | — |  |
| Windows | `column-hide-tab-bar` | Hide the focused tab group's bar; its tabs take the space | — |  |
| Windows | `column-set-display` | Show the rows around the focused window as tabs or stacked | — |  |
| Windows | `column-show-tab-bar` | Show the focused tab group's bar | — |  |
| Windows | `column-toggle-tab-bar` | Show or hide the focused tab group's bar | — |  |
| Windows | `window-minimize` | Minimize the focused floating window, or the given window | — |  |
| Windows | `window-restore-minimized` | Restore the latest minimized window on this workspace | — |  |
| Windows | `window-toggle-maximize` | Toggle full width for the focused column | — |  |
| Scratchpad | `scratchpad-focus-next` | Focus the next visible scratchpad window | — |  |
| Scratchpad | `scratchpad-window-show-next` | Show only the next scratchpad window | — |  |
| Scratchpad | `scratchpad-window-show-previous` | Show only the previous scratchpad window | — |  |
| Scratchpad | `window-move-to-scratchpad` | Move the focused window into a scratchpad | — |  |
| Scratchpad | `window-restore-from-scratchpad` | Return a scratchpad window to its saved workspace | — |  |
| Workspaces | `window-move-to-workspace-silent` | Move the focused window to the selected workspace silently | — |  |
| Workspaces | `window-move-to-workspace-silent-next` | Move the focused window to the next workspace silently | — |  |
| Workspaces | `window-move-to-workspace-silent-previous` | Move the focused window to the previous workspace silently | — |  |
| Workspaces | `workspace-move-to-output` | Move the active or selected workspace to an output | — |  |
| Workspaces | `workspace-move-to-output-down` | Move the workspace to the output below | — |  |
| Workspaces | `workspace-move-to-output-left` | Move the workspace to the output left | — |  |
| Workspaces | `workspace-move-to-output-next` | Move the workspace to the next output | — |  |
| Workspaces | `workspace-move-to-output-previous` | Move the workspace to the previous output | — |  |
| Workspaces | `workspace-move-to-output-right` | Move the workspace to the output right | — |  |
| Workspaces | `workspace-move-to-output-up` | Move the workspace to the output above | — |  |
| Workspaces | `workspace-swap-active-output-down` | Swap active workspace windows with the output below | — |  |
| Workspaces | `workspace-swap-active-output-left` | Swap active workspace windows with the output left | — |  |
| Workspaces | `workspace-swap-active-output-next` | Swap active workspace windows with the next output | — |  |
| Workspaces | `workspace-swap-active-output-previous` | Swap active workspace windows with the previous output | — |  |
| Workspaces | `workspace-swap-active-output-right` | Swap active workspace windows with the output right | — |  |
| Workspaces | `workspace-swap-active-output-up` | Swap active workspace windows with the output above | — |  |
| Workspaces | `workspace-toggle-show-desktop` | Minimize or restore the workspace's floating windows | — |  |
| Overview | `overview-close` | Close the workspace overview | — |  |
| Overview | `overview-open` | Open the workspace overview | — |  |
| System | `cheatsheet-close` | Hide the keybind cheatsheet | — |  |
| System | `cheatsheet-open` | Show the keybind cheatsheet | — |  |
| System | `cheatsheet-toggle` | Show or hide the keybind cheatsheet | — |  |
| System | `config-reload` | Reload the configuration file | — |  |
| System | `cursor-hide` | Hide the cursor until pointer activity | — |  |
| System | `cursor-show` | Show the cursor and restart its inactivity timeout | — |  |
| System | `dpms-on` | Power on one output, or every output when bare | — |  |
| System | `effect-border-cycle` | Cycle the current or named border pool | — |  |
| System | `effect-border-reset` | Clear runtime state and resolve configuration | — |  |
| System | `effect-border-set` | Select a border preset/pool, or suppress with off | — |  |
| System | `effect-border-toggle` | Toggle border-slot suppression | — |  |
| System | `effect-cursor-cycle` | Cycle the current or named cursor pool | — |  |
| System | `effect-cursor-reset` | Clear runtime state and resolve configuration | — |  |
| System | `effect-cursor-set` | Select a cursor preset/pool, or suppress with off | — |  |
| System | `effect-cursor-toggle` | Toggle cursor-slot suppression | — |  |
| System | `effect-screen-cycle` | Cycle the current or named screen pool | — |  |
| System | `effect-screen-reset` | Clear runtime state and resolve configuration | — |  |
| System | `effect-screen-set` | Select a screen preset/pool, or suppress with off | — |  |
| System | `effect-screen-toggle` | Toggle screen-slot suppression | — |  |
| System | `effect-window-cycle` | Cycle the current or named window pool | — |  |
| System | `effect-window-reset` | Clear runtime state and resolve configuration | — |  |
| System | `effect-window-set` | Select a window preset/pool, or suppress with off | — |  |
| System | `effect-window-toggle` | Toggle window-slot suppression | — |  |
| System | `keyboard-layout-next` | Switch one keyboard to its next configured layout | — |  |
| System | `output-disable` | Remove an output from the desktop | — |  |
| System | `output-enable` | Add an output to the desktop | — |  |
| System | `output-sdr-white` | Set an output's live SDR reference white in cd/m2 | — |  |
| System | `output-toggle` | Add or remove an output from the desktop | — |  |
| System | `shortcuts-inhibit-toggle` | Toggle shortcuts inhibition for the focused surface | — |  |
| System | `submap` | Enter a submap layer, or leave one with 'reset' | — |  |

## Workspace and tab keys

- **Go to workspace:** `Mod+Alt+Up` / `Mod+Alt+WheelUp` previous;
  `Mod+Alt+Down` / `Mod+Alt+WheelDown` next; `Mod+1..9` direct.
- **Move the focused window to another workspace:** `Mod+Shift+Up/Down`
  and `Mod+Shift+WheelUp/Down`.
- **Reorder the current workspace:** `Mod+Ctrl+Shift+Up/Down` and
  `Mod+Ctrl+Shift+WheelUp/Down`.
- **Move the focused column/group to a numbered workspace:**
  `Mod+Ctrl+Shift+1..9`. Umbriel has no numbered workspace-reorder action;
  use the arrow/wheel binds to change workspace order.
- **Quick back-and-forth:** `Mod+grave` last window; `Mod+Alt+Tab` last workspace.
- **Column ends:** `Mod+Home/End` focus first/last; `Mod+Shift+Home/End` move the column there.
- **Force close / pin:** `Mod+Alt+Q` kill; `Mod+Alt+P` pin.
- **Scratchpad:** `Mod+Alt+S` move the focused window in/out;
  `Mod+Alt+Space` show/hide the pad.
- **Layout:** `Mod+Alt+L` cycles scrolling, dwindle, master and stacking.
- **Swap windows:** `Mod+Shift+Alt+Left/Right` swaps with the left/right window.
- **Column to adjacent workspace:** `Mod+Shift+Page_Up/Page_Down` moves the
  whole column to the previous/next workspace.
- **Center a float:** `Mod+Alt+C`.
- **Inside a tab group:** `Mod+Alt+Left/Right` focuses the previous/next tab;
  `Mod+Ctrl+Alt+Left/Right` moves the tab. `Mod+Ctrl+Up/Down` still moves the
  window vertically; `Mod+Ctrl+Left/Right` moves the whole column.

## Differences to remember

- Niri `Mod+U`, `Mod+Page_Down`, `Mod+Page_Up` were workspace next/previous;
  they now live on `Mod+Alt+Up/Down` and the wheel.
- `Mod+Shift+E` and `Ctrl+Alt+Delete` use `session-quit` (asks confirmation).
- `Mod+Shift+P` is `dpms-off`; add a `dpms-on` bind (e.g. `Mod+Alt+D`) if
  you want a way back without relying on input wake.
- Niri `expel-window-from-column` maps to `window-consume-or-expel-right`;
  Umbriel's toggle can differ from Niri's unconditional expel.
- Niri layer rules (Noctalia backdrop/bar blur) are not keybinds; the
  Noctalia docs add a `[[layer_rule]]` for the bar/panels.

## Reference setups

- Noctalia docs `compositor-settings/umbriel.mdx`: recommended binds,
  appearance, layer blur, overview type-to-launch.
- `hkn-alp/.nixos`: NixOS module using `programs.umbriel.enable`, Noctalia,
  and the Luciole portal.
- `msakhraoui/umbriel-dotfiles`: scratchpads, overview, tabs, output focus.
- `silvalexx/tomoe`: scratchpads, window-kill/pin, tabs, silent workspace moves.
- `C-Fuego/fuego-dotfiles`: full Niri-to-Umbriel port (cheatsheet, outputs,
  column first/last, extents).
- More: `mabobylev/dotfiles`, `1Hung1/umbriel-noctalia-dots`,
  `abimagnus/Noctalia-Umbriel`, `CheikhNaro/umbrielDotfiles`,
  `Schnee111/dotfiles`.
