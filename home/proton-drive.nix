# Proton Drive desktop (github.com/zhafribs/Proton-Drive-Linux-Cli).
#
# The GUI package ships `proton-engine` (Rust two-way sync) and Proton's
# official CLI. This unit is what the GUI's Start/Stop and "start at login"
# controls expect: it looks up the user unit by this exact name.
{ ... }:

{
  systemd.user.services.proton-sync = {
    Unit = {
      Description = "Proton Drive folder sync (official CLI)";
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "/run/current-system/sw/bin/proton-engine --loop";
      Environment = [ "PROTON_DRIVE_BIN=/run/current-system/sw/bin/proton-drive" ];
      Restart = "on-failure";
      RestartSec = "15s";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
