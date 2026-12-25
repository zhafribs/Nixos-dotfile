# Proton Drive desktop (github.com/zhafribs/Proton-Drive-Linux-Cli).
#
# This unit only runs the sync engine (`proton-engine`). The GUI/tray app is
# `proton-drive-gui` and is started by niri from home/niri/settings.nix.
#
# The GUI package ships `proton-engine` (Rust two-way sync) and Proton's
# official CLI. This unit is what the GUI's Start/Stop and "start at login"
# controls expect: it looks up the user unit by this exact name.
{pkgs, ...}: {
  systemd.user.services.proton-sync = {
    Unit = {
      Description = "Proton Drive folder sync (official CLI)";
      After = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.proton-drive}/bin/proton-engine --loop";
      Environment = ["PROTON_DRIVE_BIN=${pkgs.proton-drive}/bin/proton-drive"];
      Restart = "on-failure";
      RestartSec = "15s";
    };
    Install.WantedBy = ["default.target"];
  };
}
