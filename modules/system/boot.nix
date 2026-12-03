# Bootloader selection and generated boot entries.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    boot.loader.systemd-boot.enable = config.my.boot.loader == "systemd-boot";
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = config.my.boot.efi;

    boot.loader.limine = lib.mkIf (config.my.boot.loader == "limine") {
      enable = true;
      efiSupport = config.my.boot.efi;
      biosSupport = !config.my.boot.efi;
      biosDevice = lib.mkIf (!config.my.boot.efi && config.my.boot.device != null) config.my.boot.device;
      maxGenerations = 10;

      # Editing a boot entry would allow init=/bin/sh; keep it off.
      enableEditor = false;

      # Scan every ESP on every attached disk and append entries for other
      # OSes (Windows, CachyOS/other Limine, systemd-boot, GRUB, rEFInd, UKIs).
      # Runs as root during the rebuild, so it uses the same sudo prompt.
      extraInstallCommands = ''
        PATH=${pkgs.util-linux}/bin:${pkgs.python3}/bin:$PATH \
          ${pkgs.python3}/bin/python3 ${../../scripts/detect-boot-entries.py} \
          /boot/limine/limine.conf || true
      '';
    };

    boot.loader.grub.enable = config.my.boot.loader == "grub";
    boot.loader.grub.efiSupport = config.my.boot.efi;
    boot.loader.grub.device = lib.mkIf (!config.my.boot.efi) config.my.boot.device;
  };
}
