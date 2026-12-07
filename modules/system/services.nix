# System services independent of the desktop session.
{
  config,
  lib,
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

    # App secrets / libsecret (Chromium, Electron, SSH askpass).
    services.gnome.gnome-keyring.enable = true;
    programs.seahorse.enable = true;

    # Flatpak runtime for apps that are not packaged in nixpkgs.
    services.flatpak.enable = true;

    # Classic dbus-daemon instead of dbus-broker. The broker logs every
    # duplicate service file at error level; the reference daemon ignores
    # them silently. Everything else (socket activation, SystemdService,
    # session bus) is handled by the same NixOS module.
    services.dbus.implementation = "dbus";

    # One copy of each XDG data dir. The default list repeats the same
    # profile through aliases (~/.nix-profile, /nix/var/nix/profiles/default,
    # /run/current-system/sw), so anything scanning them sees each service
    # file more than once.
    environment.sessionVariables.XDG_DATA_DIRS = lib.mkForce [
      "${config.services.displayManager.sessionData.desktops}/share"
      "${config.users.users.${config.my.username}.home}/.local/share/flatpak/exports/share"
      "/var/lib/flatpak/exports/share"
      "/etc/profiles/per-user/${config.my.username}/share"
      "/run/current-system/sw/share"
    ];
    # ... otherwise every profile below appends /share again through the
    # aliases (~/.nix-profile, /nix/var/nix/profiles/default, ...).
    environment.profileRelativeSessionVariables.XDG_DATA_DIRS = lib.mkForce [];

    # greetd's PAM stack includes login, whose gnome-keyring module starts
    # before the user keyring daemon exists (gkr-pam: unable to locate daemon
    # control file). Use the same stack without the keyring lines for greetd.
    security.pam.services.greetd.text = lib.mkForce (
      lib.concatLines (
        lib.filter (line: !(lib.hasInfix "pam_gnome_keyring" line))
        (lib.splitString "\n" config.security.pam.services.login.text)
      )
    );
  };
}
