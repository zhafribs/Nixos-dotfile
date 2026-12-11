# Desktop-adjacent hardware services.
{
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;
  services.libinput.enable = true;

  # File manager: thumbnails, trash, and mount support.
  services.gvfs.enable = true;
  services.tumbler.enable = true;
}
