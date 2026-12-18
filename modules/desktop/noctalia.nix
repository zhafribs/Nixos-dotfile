# Noctalia desktop shell.
{
  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true; # NetworkManager, Bluetooth, UPower, PPD
  };
}
