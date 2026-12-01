# Proton Drive: login sync + instant save uploads + Dolphin Places.
#
# Data (~/ProtonDrive), credentials (~/.config/rclone/rclone.conf) and bisync
# state (~/.cache/rclone/bisync) stay outside this repo.

{ config, lib, pkgs, ... }:

let
  repo = "${config.home.homeDirectory}/nixos-btw";
in
{
  systemd.user.services.proton-sync = {
    Unit = {
      Description = "Proton Drive two-way sync";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${repo}/scripts/proton-sync.sh";
      Environment = [ "PATH=/run/current-system/sw/bin" ];
      TimeoutStartSec = "2h";
      Nice = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.timers.proton-sync = {
    Unit.Description = "Periodic Proton Drive sync";
    Timer = {
      OnBootSec = "2m";
      OnUnitActiveSec = "15m";
      Persistent = true;
      Unit = "proton-sync.service";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  systemd.user.services.proton-watch = {
    Unit = {
      Description = "Proton Drive instant upload watcher";
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${repo}/scripts/proton-watch.sh";
      Environment = [ "PATH=/run/current-system/sw/bin" ];
      Restart = "on-failure";
      RestartSec = "10s";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
