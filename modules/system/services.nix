# System services independent of the desktop session.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    services.fprintd.enable = true;
    services.hardware.bolt.enable = true;
    services.udisks2.enable = true;

    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    # Keep previous-boot logs across a freeze/reboot, and flush often enough
    # that the last few seconds survive a hard lockup.
    services.journald.settings.Journal = {
      Storage = "persistent";
      SyncIntervalSec = "30s";
    };

    # Lightweight heartbeat (network, load, top CPU processes) flushed every
    # few seconds so the last line before a hard freeze survives a reboot.
    systemd.services.freeze-heartbeat = {
      description = "Flush a lightweight freeze-diagnosis heartbeat to /var/log/freeze-heartbeat.log";
      wantedBy = ["multi-user.target"];
      after = ["local-fs.target"];
      path = with pkgs; [bash coreutils gawk iproute2 iputils procps];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.bash}/bin/bash ${../../scripts/system/freeze-heartbeat.sh}";
        Restart = "always";
        RestartSec = 2;
        Nice = 10;
      };
    };

    # App secrets / libsecret (Chromium, Electron, SSH askpass).
    services.gnome.gnome-keyring.enable = true;
    programs.seahorse.enable = true;

    # Flatpak runtime for apps that are not packaged in nixpkgs.
    services.flatpak.enable = true;

    # Keep the NixOS default: dbus-broker. It logs duplicate service files at
    # error level, but that avoids a critical dbus-implementation switch on
    # machines installed with broker. Classic dbus-daemon is opt-in only.
    services.dbus.implementation = "broker";

    # One copy of each XDG data dir. The default list repeats the same
    # profile through aliases (~/.nix-profile, /nix/var/nix/profiles/default,
    # /run/current-system/sw), so anything scanning them sees each service
    # file more than once.
    environment.sessionVariables.XDG_DATA_DIRS = lib.mkForce [
      "${config.services.displayManager.sessionData.desktops}/share"
      # Unwrapped GSettings clients (umbriel-settings, gsettings) need the schema.
      "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
      "/var/lib/flatpak/exports/share"
      "/etc/profiles/per-user/${config.my.username}/share"
      "/run/current-system/sw/share"
    ];
    # ... otherwise every profile below appends /share again through the
    # aliases (~/.nix-profile, /nix/var/nix/profiles/default, ...).
    environment.profileRelativeSessionVariables.XDG_DATA_DIRS = lib.mkForce [];

    # greetd includes login's PAM stack, so the login keyring is unlocked at
    # login. Removing the keyring lines here would make every boot prompt for
    # the keyring password; the gkr-pam journal line is harmless.
  };
}
