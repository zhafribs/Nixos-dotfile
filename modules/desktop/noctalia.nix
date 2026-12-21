# Noctalia desktop shell.
{lib, ...}: {
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    recommendedServices.enable = true; # NetworkManager, Bluetooth, UPower, PPD
  };

  # A Wayland ECONNRESET exits Noctalia cleanly, so on-failure would leave a
  # gray session without the shell; restart while the graphical session lives.
  systemd.user.services.noctalia.serviceConfig.Restart = lib.mkForce "always";
}
