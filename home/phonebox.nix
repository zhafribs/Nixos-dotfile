# PhoneBox: turn the old phone into a desk panel for this PC.
#
# The agent is the upstream prebuilt release (pkgs/phonebox-agent). The phone
# app is installed separately, and each PC pairs with the phone on its own:
# pairing and device state live in ~/.config/PhoneBox. The shared pages,
# shortcuts and settings live in home/apps/phonebox and are applied by
# scripts/system/phonebox-sync (activate.sh runs it on every switch).
{
  config,
  pkgs,
  lib,
  ...
}: let
  phonebox = pkgs.callPackage ../pkgs/phonebox-agent {};
  # Helpers the agent looks up in PATH for its widgets.
  helpers = with pkgs; [
    playerctl
    pulseaudio # pactl
    wtype # key macros on wlroots Wayland
    librsvg # app icons
    ffmpeg # radio, soundboard, IP cameras
    android-tools # adb, for USB/LAN app updates
  ];
in {
  home.packages = [phonebox] ++ helpers;

  systemd.user.services.phonebox = {
    Unit = {
      Description = "PhoneBox agent";
      After = ["network-online.target"];
      Wants = ["network-online.target"];
    };
    Service = {
      # The GitHub widget runs `gh auth status`, which only sees the token
      # through GH_TOKEN (fish exports it; this service does not run fish).
      ExecStart = "${pkgs.bash}/bin/bash -c 'GH_TOKEN=$(cat \"$HOME/.config/secrets/github_token\") exec ${phonebox}/bin/PhoneBoxAgent'";
      Restart = "on-failure";
      RestartSec = 3;
      Environment = [
        # Shortcuts inherit this PATH, so it needs the Home Manager profile
        # (fzf, opencode, ...), not only the system profile.
        "PATH=${lib.makeBinPath helpers}:${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/run/wrappers/bin:/usr/bin:/bin"
      ];
    };
    Install.WantedBy = ["default.target"];
  };
}
