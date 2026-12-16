# Umbriel keybinds

Current map for `home/apps/umbriel/config.d/keybinds.toml`. `Mod` is Super.
Validate after edits with `umbriel config validate -c home/apps/umbriel/config.toml`.

## The formula

Read every chord as:

```
Mod + [Shift] + [Ctrl] + [Alt] + key
```

| Prefix | Verb | Use |
|---|---|---|
| `Mod` | **Look** | Focus a window, column or tab |
| `Mod+Ctrl` | **Move inside** | Move the focused window or column within the workspace |
| `Mod+Alt` | **Tabs / floats / extras** | Tab focus, swap, pin, center, scratchpad, fullscreen |
| `Mod+Ctrl+Alt` | **Consume/expel + tab move** | Pull windows into a column, move tabs |
| `Mod+Shift` | **Go to workspace** | Switch workspace, previous/next, last |
| `Mod+Shift+Alt` | **Send window to workspace** | Move the focused window to another workspace |
| `Mod+Shift+Ctrl` | **Send column to workspace / reorder** | Move a column, or reorder the workspace itself |

### Directions

- **Left/Right = horizontal**: column focus, column move, tab focus, tab move.
- **Up/Down = vertical**: window focus, window move, workspace order.
- **WheelUp/WheelDown = Left/Right** for horizontal actions.
- **Shift+WheelUp/Down = Shift+Up/Down** for workspace navigation.
- On the `Ctrl+Shift` layer, Wheel moves the column to the previous/next workspace; workspace reordering uses `Ctrl+Shift+Alt+Wheel`.

### Brackets and numbers

- `Mod+Alt+BracketLeft/Right` = **swap windows** left/right.
- `Mod+Ctrl+Alt+BracketLeft/Right` = **move tabs** left/right.
- Workspace numbers always need Shift:
  - `Mod+Shift+1..9` = **go** to workspace.
  - `Mod+Shift+Alt+1..9` = **send window** there.
  - `Mod+Shift+Ctrl+1..9` = **send column** there.

### Remember it in three sentences

1. **“Mod looks, Ctrl moves, Shift crosses.”**
2. **“Alt is tabs/floats; Ctrl+Alt is consume/expel and tab moves.”**
3. **“No Shift for focus or movement inside a workspace — Shift is for workspaces, plus the fullscreen exception.”**

`grave` is the backtick/tilde key (<kbd>`</kbd>), above Tab and left of <kbd>1</kbd>.

## Focus

| Key | Action |
|---|---|
| `Mod+Left` / `Mod+WheelUp` | Focus column left |
| `Mod+Right` / `Mod+WheelDown` | Focus column right |
| `Mod+Up` | Focus window up |
| `Mod+Down` | Focus window down |
| `Mod+Home` / `Mod+End` | Focus first / last column |
| `Mod+grave` | Focus previous window |
| `Mod+Alt+Left` / `Mod+Alt+WheelUp` | Focus previous tab |
| `Mod+Alt+Right` / `Mod+Alt+WheelDown` | Focus next tab |
| `Mod+Alt+V` | Focus floating/tiling window |

## Windows

| Key | Action |
|---|---|
| `Mod+Q` | Close window |
| `Mod+Alt+Q` | Force-kill window |
| `Mod+Shift+F` | Toggle fullscreen |
| `Mod+Ctrl+V` | Toggle floating |
| `Mod+Alt+P` | Pin above others |
| `Mod+Alt+C` | Center floating window |
| `Mod+F` | Maximize column |
| `Mod+R` / `Mod+Shift+R` | Cycle column width forward / back |
| `Mod+Equal` / `Mod+Minus` | Widen / narrow column |
| `Mod+Ctrl+Up` / `Mod+Ctrl+Down` | Move window up / down |
| `Mod+Ctrl+Left` / `Mod+Ctrl+WheelUp` | Move column left |
| `Mod+Ctrl+Right` / `Mod+Ctrl+WheelDown` | Move column right |
| `Mod+Ctrl+Home` / `Mod+Ctrl+End` | Move column to first / last |
| `Mod+Ctrl+Alt+Left` / `Mod+Ctrl+Alt+WheelUp` | Consume or expel left |
| `Mod+Ctrl+Alt+Right` / `Mod+Ctrl+Alt+WheelDown` | Consume or expel right |
| `Mod+Alt+BracketLeft` / `Mod+Alt+BracketRight` | Swap with window left / right |
| `Mod+G` | Toggle tabbed column |
| `Mod+Alt+S` / `Mod+Alt+Space` | Move to scratchpad / show-hide scratchpad |
| `Mod+Alt+L` | Cycle workspace layout |
| `Mod+O` | Toggle overview |

## Workspaces

| Key | Action |
|---|---|
| `Mod+Shift+1..9` | Switch to workspace 1–9 |
| `Mod+Shift+Up` / `Mod+Shift+WheelUp` | Previous workspace |
| `Mod+Shift+Down` / `Mod+Shift+WheelDown` | Next workspace |
| `Mod+Shift+Tab` | Previous workspace (quick back-and-forth) |
| `Mod+Shift+Alt+1..9` | Move focused window to workspace |
| `Mod+Shift+Alt+Up` / `Mod+Shift+Alt+WheelUp` | Move window to previous workspace |
| `Mod+Shift+Alt+Down` / `Mod+Shift+Alt+WheelDown` | Move window to next workspace |
| `Mod+Shift+Ctrl+1..9` | Move focused column to workspace |
| `Mod+Shift+Page_Up` / `Mod+Shift+Page_Down` | Move column to previous / next workspace |
| `Mod+Shift+Ctrl+WheelUp` / `Mod+Shift+Ctrl+WheelDown` | Move column to previous / next workspace |
| `Mod+Ctrl+Shift+Up` / `Mod+Ctrl+Shift+Alt+WheelUp` | Reorder workspace up |
| `Mod+Ctrl+Shift+Down` / `Mod+Ctrl+Shift+Alt+WheelDown` | Reorder workspace down |
| `Mod+Alt+L` | Cycle workspace layout |
| `Mod+O` | Toggle overview |
| `Mod+Ctrl+D` | Spawn Discord on its named workspace |

## Tab groups

| Key | Action |
|---|---|
| `Mod+Alt+Left` / `Mod+Alt+WheelUp` | Focus previous tab |
| `Mod+Alt+Right` / `Mod+Alt+WheelDown` | Focus next tab |
| `Mod+Ctrl+Alt+BracketLeft` | Move tab previous |
| `Mod+Ctrl+Alt+BracketRight` | Move tab next |
| `Mod+G` | Toggle tabbed column |

## Applications

| Key | Action |
|---|---|
| `Mod+B` | Firefox |
| `Mod+C` / `XF86Calculator` | Calculator |
| `Mod+E` | Luciole |
| `Mod+N` | Notes |
| `Mod+T` | Terminal |
| `Mod+Y` | Text editor |
| `Ctrl+Shift+Escape` | btop |
| `Mod+Ctrl+D` | Discord |
| `Mod+Shift+Z` | Umbriel settings (press again to close) |

## Noctalia

| Key | Action |
|---|---|
| `Mod+V` | Clipboard |
| `Mod+X` | Control centre |
| `Mod+Z` | Noctalia settings |
| `Mod+Space` | Launcher |
| `Mod+Tab` | Window switcher |
| `Alt+Tab` | Window switcher reverse |
| `Mod+Shift+A` | Notifications |
| `Mod+Shift+L` | Lock screen |
| `Mod+Shift+Q` | Session menu |
| `Mod+Shift+W` | Wallpaper |
| `Mod+Shift+Slash` | Keybind cheatsheet |
| `Mod+Alt+Period` | Emoji picker |

## Screenshots, tools, system

| Key | Action |
|---|---|
| `Print` | Screenshot region |
| `Mod+Print` | Screenshot screen |
| `Shift+Print` | Screenshot window |
| `Mod+Shift+O` | OCR region to clipboard |
| `Mod+Shift+G` | Scan QR code |
| `Mod+Shift+C` | Pick colour |
| `Mod+Shift+M` | Recognise playing music |
| `Ctrl+Alt+Delete` | Quit session |
| `Mod+Shift+P` | Power off monitors |
| `Mod+Shift+Ctrl+P` | Power monitors on |
| `Mod+Shift+S` | Lock and suspend |
| `Mod+Shift+H` | Hibernate |
| `Alt+F4` | Switch mic: Discord / TeamSpeak |
| `XF86AudioLowerVolume` / `XF86AudioRaiseVolume` | Volume down / up |
| `XF86AudioMute` | Mute |
| `XF86MonBrightnessDown` / `XF86MonBrightnessUp` | Brightness down / up |

## Useful unbound actions

These exist in Umbriel but have no binding. Add them under `[keybinds]` if needed.

| Group | Actions |
|---|---|
| Focus | `window-focus-next`, `window-focus-previous`, `window-focus-warp`, `window-focus-or-output-*`, `window-focus-or-workspace-*`, `output-focus-*`, `column-focus-tab`, `scratchpad-focus-next` |
| Windows | `window-minimize`, `window-restore-minimized`, `window-toggle-maximize-to-edges`, `window-swap-up/down/next/previous`, `window-move-left/right`, `window-set-region`, `window-set-primary-extent`, `window-set-secondary-extent`, `window-cycle-secondary-extent`, `window-modify-width/height`, `window-move-to-output-*` |
| Tabs | `column-show-tab-bar`, `column-hide-tab-bar`, `column-toggle-tab-bar`, `column-set-display` |
| Workspaces | `window-move-to-workspace-silent*`, `workspace-move-to-output-*`, `workspace-swap-active-output-*`, `workspace-toggle-show-desktop` |
| System | `config-reload`, `cheatsheet-toggle`, `cursor-show`, `cursor-hide`, effect cycle/set/toggle actions |

## Niri differences

`home/niri/binds/` mirrors this map where Niri supports the action:

- `Shift` is the workspace layer; `Mod+1..9` are unbound in favour of
  `Mod+Shift+1..9`.
- `WheelUp/Down` is horizontal, same as `Left/Right`; `WheelLeft/Right` is unused.
- `Mod+F` maximises the column; `Mod+Shift+F` is fullscreen.
- Swap uses `Mod+Alt+BracketLeft/Right`.
- Tab focus uses `Mod+Alt+Left/Right` and tab move uses
  `Mod+Ctrl+Alt+BracketLeft/Right`; Niri has no separate tab actions, so the
  bindings call `focus-window-up/down` and `move-window-up/down`.
- Column first/last move uses `Mod+Ctrl+Home/End`.
- Niri has no equivalent for Umbriel's force-kill (`Mod+Alt+Q`), pin
  (`Mod+Alt+P`), scratchpad (`Mod+Alt+S`/`Space`) or layout cycle
  (`Mod+Alt+L`), so those are omitted. `Mod+Shift+Z` opens Niri's own
  `niri-settings` GUI instead of `umbriel-settings`.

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
