# Noctalia desktop shell system integration. The user service and package
# wrapper live in the upstream Home Manager module (home/noctalia.nix).
{...}: {
  programs.noctalia = {
    enable = true;
    systemd.enable = false;
    recommendedServices.enable = true; # NetworkManager, Bluetooth, UPower, PPD
  };
}
