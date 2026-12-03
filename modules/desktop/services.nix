# Desktop-adjacent hardware services.
{
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;
  services.printing.enable = true;
  services.libinput.enable = true;
}
