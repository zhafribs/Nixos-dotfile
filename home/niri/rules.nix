# Window and layer rules. Order matters: later rules win, so the fullscreen
# rules must stay after the rounded/blur defaults.
{...}: ''
  // Rounded windows (pairs with Noctalia's look).
  window-rule {
      geometry-corner-radius 10
      clip-to-geometry true
  }

  // Dim inactive windows (CachyOS uses 0.85 inactive opacity).
  window-rule {
      match is-active=false
      opacity 0.85
  }

  // Noctalia's and Niri's settings windows float and keep their size.
  window-rule {
      match app-id="dev.noctalia.Noctalia"
      open-floating true
      default-column-width { fixed 1080; }
      default-window-height { fixed 920; }
  }
  window-rule {
      match app-id="dev.noctalia.NiriSettings"
      open-floating true
      default-column-width { fixed 1080; }
      default-window-height { fixed 920; }
  }

  // Luciole: main window follows the middle column preset; the file picker
  // floats centered at half width.
  window-rule {
      match app-id=r#"^dev\.noctalia\.luciole$"#
      default-column-width { proportion 0.5; }
  }
  window-rule {
      match app-id=r#"^dev\.noctalia\.luciole-chooser$"#
      open-floating true
      default-column-width { proportion 0.5; }
      default-window-height { proportion 0.7; }
  }

  // Window rules ported from CachyOS Noctalia (Hyprland -> niri).

  // Picture-in-Picture floats without stealing focus.
  window-rule {
      match title=r#"^([Pp]icture[-\s]?[Ii]n[-\s]?[Pp]icture)(.*)$"#
      open-floating true
      open-focused false
  }

  // Games launched by Steam / gamescope open fullscreen.
  window-rule {
      match app-id=r#"^steam_app_.*$"#
      open-fullscreen true
  }
  window-rule {
      match app-id="gamescope"
      open-fullscreen true
  }

  // Steam popups.
  window-rule {
      match app-id="steam" title="^(Friends List)$"
      open-floating true
  }
  window-rule {
      match app-id="steam" title=r#"^(Launching\.{3})$"#
      open-floating true
  }

  // Steam toasts must not steal focus / warp the pointer mid-game.
  window-rule {
      match app-id="steam" title=r#"^notificationtoasts_\d+_desktop$"#
      open-floating true
      open-focused false
      default-floating-position x=10 y=10 relative-to="bottom-right"
  }

  // Wine/Proton helper windows.
  window-rule {
      match app-id=r#".*\.exe$"#
      open-floating true
  }

  // Calculator.
  window-rule {
      match app-id=r#"^(org\.gnome\.Calculator|gnome-calculator)$"#
      open-floating true
      default-column-width { fixed 420; }
      default-window-height { fixed 680; }
  }

  // Utility dialogs.
  window-rule {
      match app-id=r#"^(qt6ct|nwg-look|kvantummanager)$"#
      open-floating true
  }

  window-rule {
      match app-id=r#"^(org\.pulseaudio\.pavucontrol|blueman-manager|nm-connection-editor)$"#
      open-floating true
  }
  window-rule {
      match title=r#"^(Winetricks.*|Protontricks.*|Open|Save As|Choose Files|Confirm to replace files|File Operation Progress|Authentication Required)$"#
      open-floating true
  }
  window-rule {
      match app-id=r#"^xdg-desktop-portal-gtk$"#
      open-floating true
  }

  // Noctalia backdrop inside niri's overview.
  layer-rule {
      match namespace="^noctalia-backdrop"
      place-within-backdrop true
  }

  // Blur (niri >= 26.04).
  window-rule {
      background-effect {
          blur true
          xray false
      }
  }

  // Fullscreen games: no rounding/clipping (keeps direct scanout) and no blur.
  window-rule {
      match app-id=r#"^(gamescope|steam_app_[0-9]+|wine|wine64|lutris|net\.lutris\..*|heroic|com\.heroicgameslauncher\.hgl)$"#
      geometry-corner-radius 0
      clip-to-geometry false
      shadow {
          off
      }
      background-effect {
          blur false
      }
  }

  layer-rule {
      match namespace=r#"^noctalia-(bar-[^"]+|notification|dock|panel|attached-panel|osd)$"#
      background-effect {
          xray false
      }
  }

  layer-rule {
      match namespace="noctalia-window-switcher"
      background-effect {
          blur true
          xray false
      }
  }
''
