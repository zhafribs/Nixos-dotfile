# Plain niri settings (no keybinds/window rules). Rendered into
# ~/.config/niri/config.kdl by ./default.nix.
{...}: ''
  input {
      keyboard {
          xkb {
              layout "us"
          }
          numlock
      }

      touchpad {
          tap
          natural-scroll
          accel-profile "flat"
      }

      mouse {
          accel-profile "flat"
      }

      // Hover to focus. "0%" means focus only windows that are already fully
      // on screen, so hovering a partially visible window will not scroll the
      // view just to focus it.
      focus-follows-mouse max-scroll-amount="0%"

      // Switching away and back returns to the previous workspace.
      workspace-auto-back-and-forth
  }

  // Built-in laptop panel. Refresh rate is chosen per monitor at login by
  // scripts/output-refresh.sh, so do not hardcode @60 here.
  output "eDP-1" {
      scale 1.0
      position x=0 y=0
  }

  // Cursor theme used by niri and Wayland/XWayland clients.
  cursor {
      xcursor-theme "Bibata-Modern-Ice"
      xcursor-size 24
      hide-when-typing
      hide-after-inactive-ms 1000
  }

  layout {
      gaps 8
      center-focused-column "never"

      preset-column-widths {
          proportion 0.33333
          proportion 0.5
          proportion 0.66667
      }

      default-column-width { proportion 0.5; }

      focus-ring {
          off
      }

      border {
          width 2
      }

      shadow {
          on
          softness 30
          spread 5
          offset x=0 y=5
          color "#0007"
      }
  }

  prefer-no-csd

  hotkey-overlay {
      skip-at-startup
  }

  screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

  // Noctalia shell (bars, launcher, notifications, lock screen, ...)
  spawn-at-startup "noctalia"

  // Match every monitor's highest refresh rate for its current resolution.
  spawn-at-startup "sh" "-c" "exec ~/.config/niri/scripts/output-refresh.sh --watch"

  // ZapFast in the tray. Uses the NVIDIA path: the app's own Intel/Wayland GL
  // context is broken upstream and its built-in autostart has the same bug.
  spawn-at-startup "zapfast-nvidia" "--start-hidden"

  // File transfer, remote desktop and Proton Drive start hidden in the tray.
  spawn-at-startup "localsend_app" "--hidden"
  spawn-at-startup "rustdesk" "--tray"
  spawn-at-startup "proton-drive-gui"

  // Allows notification actions / window activation from Noctalia.
  debug {
      honor-xdg-activation-with-invalid-serial
  }

  blur {
      passes 3
      offset 3.0
      noise 0.03
      saturation 1.0
  }
''
