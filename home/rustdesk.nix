# RustDesk: run the server in the user session so it can use the Wayland
# portal (screen capture + input) and accept connections while the window is
# in the tray. `rustdesk --tray` alone does NOT start the server (upstream
# core_main.rs: that branch only starts the tray GUI).
{ pkgs, ... }:

{
  systemd.user.services.rustdesk = {
    Unit = {
      Description = "RustDesk server (Wayland portal)";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.rustdesk-flutter}/bin/rustdesk --server";
      Restart = "on-failure";
      RestartSec = "5s";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
