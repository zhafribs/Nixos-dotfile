# Noctalia desktop shell.
{pkgs, ...}: {
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true; # NetworkManager, Bluetooth, UPower, PPD

    # Path plugin sources mark every discovered plugin as installed. Keep the
    # main Plugins list to enabled plugins; Browse Plugin Store still shows all.
    package = pkgs.noctalia.overrideAttrs (old: {
      patches = (old.patches or []) ++ [../../patches/noctalia-enabled-plugins.patch];
    });
  };
}
