# Niri compositor and its session wrapper.
{pkgs, ...}: let
  # niri 26.04's session script still calls the deprecated bare
  # `systemctl --user import-environment`, which prints a warning on the login
  # VT. Backport upstream's dbus call to the installed script so the cached
  # compositor does not need a Rust rebuild. Remove when nixpkgs niri has it.
  niriPatched =
    pkgs.runCommand "niri-${pkgs.niri.version}-session-fix" {
      passthru.providedSessions = ["niri"];
    } ''
      cp -a ${pkgs.niri} $out
      chmod -R u+w $out
      sed -i 's|^    systemctl --user import-environment$|    dbus-update-activation-environment --systemd --all|' \
        $out/bin/niri-session
      sh -n $out/bin/niri-session
    '';
in {
  programs.niri = {
    enable = true;
    package = niriPatched;
  };

  # Use the GTK portal for file dialogs (we use Dolphin as the file manager
  # instead of Nautilus).
  programs.niri.useNautilus = false;

  # niri's NixOS module leaves XWayland disabled; Steam and most games need it.
  programs.xwayland.enable = true;
}
