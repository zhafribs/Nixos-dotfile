# User-facing `my.*` options. Implementation lives in modules/system, modules/hardware, etc.
{
  config,
  lib,
  local,
  ...
}: let
  hardware = config.my.hardware;

  # Kernel policy follows the detected hardware: legacy NVIDIA gets the old
  # LTS-only set, everything else gets normal (Stable with an LTS fallback).
  legacyNvidiaGenerations = ["fermi" "kepler" "maxwell" "pascal" "volta"];
  defaultKernelPolicy =
    if builtins.elem hardware.nvidia.generation legacyNvidiaGenerations
    then "old"
    else "normal";
in {
  options.my = {
    username = lib.mkOption {
      type = lib.types.str;
      default = local.username;
      description = "Primary user account name.";
    };

    userDescription = lib.mkOption {
      type = lib.types.str;
      default = local.fullName;
      description = "GECOS / full name for the primary user.";
    };

    timeZone = lib.mkOption {
      type = lib.types.str;
      default = local.timeZone;
    };

    keyboardLayout = lib.mkOption {
      type = lib.types.str;
      default = local.keyboardLayout;
    };

    kernelPolicy = lib.mkOption {
      type = lib.types.enum [
        "normal"
        "old"
      ];
      default = defaultKernelPolicy;
      description = ''
        Kernel set chosen from the hardware profile. "normal" uses Stable
        with an LTS fallback, and "old" uses LTS only.
      '';
    };

    boot = {
      loader = lib.mkOption {
        type = lib.types.enum [
          "limine"
          "systemd-boot"
          "grub"
        ];
        default = "limine";
        description = ''
          Bootloader. Limine is the default; systemd-boot and GRUB remain
          selectable per host.
        '';
      };
      efi = lib.mkOption {
        type = lib.types.bool;
        default = true;
      };
      device = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Disk for GRUB/Limine when booting in BIOS mode, e.g. /dev/sda.";
      };
      secureBoot = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = ''
          Sign Limine with sbctl keys and enroll them while the firmware is
          in Setup Mode, so the system boots with Secure Boot enabled.
          Requires the Limine loader.
        '';
      };
    };
  };
}
