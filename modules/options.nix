# User-facing `my.*` options. Implementation lives in modules/system, modules/hardware, etc.
{
  config,
  lib,
  local,
  ...
}: let
  hardware = config.my.hardware;

  # Kernel policy follows the detected hardware: legacy NVIDIA gets LTS only,
  # laptops and brand-new/unknown hardware get Stable, mature desktops get Zen.
  legacyNvidiaGenerations = ["fermi" "kepler" "maxwell" "pascal" "volta"];
  defaultKernelPolicy =
    if builtins.elem hardware.nvidia.generation legacyNvidiaGenerations
    then "legacy"
    else if
      hardware.formFactor
      == "laptop"
      || hardware.gpu == "none"
      || (hardware.gpu == "nvidia" && (hardware.nvidia.generation == "auto" || hardware.nvidia.generation == "blackwell"))
    then "balanced"
    else "performance";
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
        "legacy"
        "balanced"
        "performance"
      ];
      default = defaultKernelPolicy;
      description = ''
        Kernel set chosen from the hardware profile. "performance" uses Zen
        with Stable and LTS fallbacks, "balanced" uses Stable with an LTS
        fallback, and "legacy" uses LTS only.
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
    };
  };
}
