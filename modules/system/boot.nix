# Bootloader selection and generated boot entries.
{
  config,
  lib,
  pkgs,
  ...
}: {
  config = {
    assertions = [
      {
        assertion = !config.my.boot.secureBoot || (config.my.boot.loader == "limine" && config.my.boot.efi);
        message = "my.boot.secureBoot requires the Limine loader on EFI.";
      }
      {
        assertion = config.my.boot.efi || config.my.boot.device != null;
        message = "BIOS boot requires my.boot.device (for example /dev/sda).";
      }
    ];

    boot.loader.systemd-boot.enable = config.my.boot.loader == "systemd-boot";
    boot.loader.systemd-boot.configurationLimit = 10;
    boot.loader.efi.canTouchEfiVariables = config.my.boot.efi;

    boot.loader.limine = lib.mkIf (config.my.boot.loader == "limine") {
      enable = true;
      # shortcut: python installer; enableNg lands in nixpkgs after our pin
      # (nixpkgs#493017), fresh-install.sh verifies the ESP meanwhile.
      efiSupport = config.my.boot.efi;
      biosSupport = !config.my.boot.efi;
      biosDevice = lib.mkIf (!config.my.boot.efi && config.my.boot.device != null) config.my.boot.device;
      maxGenerations = 10;

      # Editing a boot entry would allow init=/bin/sh; keep it off.
      enableEditor = false;

      # Sign Limine with sbctl keys; while the firmware is in Setup Mode the
      # installer enrolls them, so a fresh install boots with Secure Boot on.
      # Keys are generated once; later rebuilds only re-sign.
      secureBoot = {
        enable = config.my.boot.secureBoot;
        autoGenerateKeys = config.my.boot.secureBoot;
        autoEnrollKeys.enable = config.my.boot.secureBoot;
      };

      # Catppuccin Mocha theme: NixOS wallpaper, matching palette, blue title.
      style = {
        wallpapers = [pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath];
        wallpaperStyle = "stretched";
        backdrop = "1E1E2E";
        graphicalTerminal = {
          background = "1E1E2E";
          foreground = "CDD6F4";
          brightBackground = "313244";
          brightForeground = "F5E0DC";
          palette = "1E1E2E;F38BA8;A6E3A1;F9E2AF;89B4FA;CBA6F7;94E2D5;CDD6F4";
          brightPalette = "585B70;F38BA8;A6E3A1;F9E2AF;89B4FA;CBA6F7;94E2D5;F5E0DC";
        };
        interface = {
          branding = "NixOS";
          brandingColor = "89B4FA";
          helpColor = "A6E3A1";
          helpColorBright = "F9E2AF";
        };
      };

      # Scan every ESP on every attached disk and append entries for other
      # OSes (Windows, CachyOS/other Limine, systemd-boot, GRUB, rEFInd, UKIs).
      # Runs as root during the rebuild, so it uses the same sudo prompt.
      # Skipped with Secure Boot: the installer enrolls limine.conf's
      # checksum into the signed binary, so appending afterwards would make
      # every boot panic on the checksum mismatch.
      extraInstallCommands = let
        efiMountPoint = config.boot.loader.efi.efiSysMountPoint;
        limineLoader = "${efiMountPoint}/efi/limine/BOOTX64.EFI";
        limineConf = "${efiMountPoint}/limine/limine.conf";
      in ''
        ${lib.optionalString config.my.boot.secureBoot ''
          # The pinned installer ignores enroll-config/sign failures. Limine has
          # no read-only enrollment check, and sbctl verify exits 0 for unsigned
          # files, so validate the enrolled hash and JSON result before cleanup.
          # nixos-install bind-mounts the target root at /mnt, making lsblk
          # report the ESP as /mnt/boot, so pin ESP_PATH instead of letting
          # sbctl auto-detect it during fresh installs.
          ESP_PATH=${efiMountPoint} ${pkgs.python3}/bin/python3 - \
            ${config.boot.loader.limine.secureBoot.sbctl}/bin/sbctl \
            ${limineLoader} ${limineConf} <<'PY'
          import hashlib
          import json
          import subprocess
          import sys
          from pathlib import Path

          sbctl, loader, config = sys.argv[1:]
          image = Path(loader).read_bytes()
          marker = b"++CONFIG_B2SUM_SIGNATURE++"
          enrolled_at = image.find(marker)
          expected = hashlib.blake2b(
              Path(config).read_bytes().strip()
          ).hexdigest().encode()
          if enrolled_at < 0 or image[
              enrolled_at + len(marker):enrolled_at + len(marker) + 128
          ] != expected:
              raise SystemExit("Limine config enrollment verification failed")
          verified = json.loads(subprocess.check_output(
              [sbctl, "verify", "--json", loader], text=True
          ))
          if len(verified) != 1 or verified[0].get("is_signed") != 1:
              raise SystemExit("Limine Secure Boot signature verification failed")
          PY
        ''}
        ${lib.optionalString (!config.my.boot.secureBoot) ''
          PATH=${pkgs.util-linux}/bin:${pkgs.python3}/bin:$PATH \
            ${pkgs.python3}/bin/python3 ${../../scripts/system/detect-boot-entries.py} \
            ${limineConf} || true
        ''}
        ${lib.optionalString config.my.boot.efi ''
          # Drop the pre-Limine loaders so the fallback file and the firmware
          # menu cannot boot anything else. Backs up the fallback first and
          # does nothing if Limine is missing.
          PATH=${lib.makeBinPath [pkgs.coreutils pkgs.diffutils pkgs.findutils pkgs.gnugrep pkgs.util-linux]} \
          ESP_DIR=${efiMountPoint} \
          EFIBOOTMGR=${pkgs.efibootmgr}/bin/efibootmgr \
            ${pkgs.bash}/bin/bash ${../../scripts/system/clean-bootloaders.sh} \
            --apply --remove-systemd-boot --quiet
        ''}
      '';
    };

    # 2 s menu wait instead of the 5 s default; press a key to hold the menu.
    boot.loader.timeout = 2;

    boot.loader.grub.enable = config.my.boot.loader == "grub";
    boot.loader.grub.efiSupport = config.my.boot.efi;
    boot.loader.grub.device =
      lib.mkIf (!config.my.boot.efi && config.my.boot.device != null)
      config.my.boot.device;

    # Verbose text splash: shows systemd's boot messages. The details theme
    # uses the TTY palette, so console.colors makes it Catppuccin Mocha.
    boot.plymouth = {
      enable = true;
      theme = "details";
    };

    console.colors = [
      "1e1e2e" # black (background)
      "f38ba8" # red
      "a6e3a1" # green
      "f9e2af" # yellow
      "89b4fa" # blue
      "cba6f7" # magenta
      "94e2d5" # cyan
      "cdd6f4" # white (text)
      "585b70" # bright black
      "f38ba8" # bright red
      "a6e3a1" # bright green
      "f9e2af" # bright yellow
      "89b4fa" # bright blue
      "cba6f7" # bright magenta
      "94e2d5" # bright cyan
      "f5e0dc" # bright white
    ];
  };
}
