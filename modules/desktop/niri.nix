# Niri compositor and its session wrapper.
{
  pkgs,
  lib,
  ...
}: let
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

      # The copied package's unit still points at the original store path.
      # Point it at the copy so the running session matches the system path.
      for unit in $out/share/systemd/user/niri.service $out/lib/systemd/user/niri.service; do
        if [ -f "$unit" ]; then
          sed -i "s|${pkgs.niri}/bin/niri|$out/bin/niri|" "$unit"
        fi
      done
    '';
in {
  # Session disabled for now; flip enable back to true to restore the Niri
  # greeter entry. The home-manager config and scripts stay in place.
  programs.niri = {
    enable = false;
    package = niriPatched;
  };

  # Use the GTK portal for file dialogs (Luciole is the file manager, not
  # Nautilus).
  programs.niri.useNautilus = false;

  # Prefer Luciole's Open/Save dialogs, falling back to GTK.
  xdg.portal.extraPortals = [pkgs.luciole];
  xdg.portal.config.niri."org.freedesktop.impl.portal.FileChooser" =
    lib.mkForce ["luciole" "gtk"];

  # niri's NixOS module leaves XWayland disabled; Steam and most games need it.
  programs.xwayland.enable = true;
}
