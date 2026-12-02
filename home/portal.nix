# Generic XDG desktop portal backend (RemoteDesktop + ScreenCast via wlr
# protocols). Starting it as a user service avoids the D-Bus activation race
# that left xdg-desktop-portal without the RemoteDesktop proxy for a session.
{ pkgs, ... }:

{
  systemd.user.services.xdg-desktop-portal-generic = {
    Unit = {
      Description = "Generic XDG desktop portal backend";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.xdg-desktop-portal-generic}/libexec/xdg-desktop-portal-generic";
      # Always share the first output; no picker dialog to wait for.
      Environment = [ "XDP_GENERIC_AUTO_SELECT=first" "RUST_LOG=info" ];
      Restart = "on-failure";
      RestartSec = "2s";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
