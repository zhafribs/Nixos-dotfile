# Plain niri settings (no keybinds/window rules). Rendered into
# ~/.config/niri/config.kdl by ./default.nix.
{
  keyboardLayout ? "us",
  gpu ? "nvidia",
}: let
  zapfastStartup =
    if gpu == "nvidia"
    then ''spawn-at-startup "zapfast-nvidia" "--start-hidden"''
    else "";
in ''
  input {
      keyboard {
          xkb {
              layout "${keyboardLayout}"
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

      // Hover to focus. Allow the view to scroll up to 30% of the screen width
      // to bring a partially visible window into focus; anything further is
      // ignored.
      focus-follows-mouse max-scroll-amount="30%"

      // Switching away and back returns to the previous workspace.
      workspace-auto-back-and-forth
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
      always-center-single-column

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

  // Motion defaults ported from Umbriel (Niri-supported subset).
  animations {
      workspace-switch {
          spring damping-ratio=1.0 stiffness=450 epsilon=0.0001
      }
      window-open {
          spring damping-ratio=1.0 stiffness=500 epsilon=0.0001
      }
      window-close {
          spring damping-ratio=1.0 stiffness=750 epsilon=0.0001
      }
      window-movement {
          spring damping-ratio=1.0 stiffness=450 epsilon=0.0001
      }
      window-resize {
          spring damping-ratio=1.0 stiffness=500 epsilon=0.0001
      }
      overview-open-close {
          spring damping-ratio=1.0 stiffness=450 epsilon=0.0001
      }
  }

  prefer-no-csd

  hotkey-overlay {
      skip-at-startup
  }

  screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

  // Noctalia shell runs as a systemd user service (programs.noctalia.systemd),
  // shared with Umbriel so it restarts after a crash.

  // ZapFast in the tray. Uses the NVIDIA path: the app's own Intel/Wayland GL
  // context is broken upstream and its built-in autostart has the same bug.
  ${zapfastStartup}

  // File transfer, remote desktop and Proton Drive start hidden in the tray.
  // LocalSend registers its tray item at startup; Noctalia's
  // StatusNotifierWatcher may not be ready yet, so wait for the bus name.
  spawn-at-startup "sh" "-c" "i=0; until busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1; do i=$((i+1)); [ $i -ge 20 ] && break; sleep 0.5; done; exec localsend_app --hidden"
  // spawn-at-startup "rustdesk" "--tray"  // disabled for hard-lockup test
  // Proton Drive also needs the StatusNotifierWatcher to exist before it
  // starts, otherwise it gives up on the tray and opens its window.
  // Keep ONE launcher: do not also enable the app's own Settings ->
  // "Open Proton Drive when I log in". Two launches make the second one
  // poke the first with show-request, which opens the window.
  spawn-at-startup "sh" "-c" "i=0; until busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1; do i=$((i+1)); [ $i -ge 20 ] && break; sleep 0.5; done; exec proton-drive-gui"

  // HyperX Cloud III S Wireless - Unofficial starts hidden in the tray once the
  // StatusNotifierWatcher is ready, so the headset tray icon appears on connect.
  spawn-at-startup "sh" "-c" "i=0; until busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1; do i=$((i+1)); [ $i -ge 20 ] && break; sleep 0.5; done; exec Ungenuity --minimized"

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
