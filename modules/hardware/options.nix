# Hardware options. Implementation lives in gpu.nix and nvidia.nix.
{
  config,
  lib,
  ...
}: let
  cfg = config.my.hardware;
  isLaptop = cfg.formFactor == "laptop";
  hasNvidia = cfg.gpu == "nvidia";
in {
  options.my.hardware = {
    cpu = lib.mkOption {
      type = lib.types.enum [
        "intel"
        "amd"
      ];
      default = "intel";
      description = "CPU vendor.";
    };

    gpu = lib.mkOption {
      type = lib.types.enum [
        "intel"
        "amd"
        "nvidia"
        "none"
      ];
      default = "none";
      description = ''
        Primary GPU. On hybrid laptops this is the discrete GPU (the one games
        should render on); the integrated GPU is described by intelIgpu /
        amdIgpu below.
      '';
    };

    formFactor = lib.mkOption {
      type = lib.types.enum [
        "desktop"
        "laptop"
      ];
      default = "desktop";
      description = "Desktop or laptop. Laptops get battery/power services.";
    };

    intelIgpu = lib.mkOption {
      type = lib.types.bool;
      default = cfg.gpu == "intel" || (cfg.cpu == "intel" && isLaptop);
      description = "Whether an Intel integrated GPU is present.";
    };

    amdIgpu = lib.mkOption {
      type = lib.types.bool;
      default = cfg.gpu == "amd" || (cfg.cpu == "amd" && isLaptop);
      description = ''
        Whether an AMD GPU is present in addition to the primary GPU (integrated
        or discrete). Used for PRIME/offload bus IDs and AMD firmware.
      '';
    };

    intelVaapiDriver = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.enum [
          "iHD"
          "i965"
        ]
      );
      default = "iHD";
      description = ''
        LIBVA_DRIVER_NAME for Intel iGPUs. "iHD" (Broadwell and newer) is the
        sane default; use "i965" for very old GPUs or null to let VA-API
        autodetect.
      '';
    };

    intelComputeRuntime = lib.mkOption {
      type = lib.types.enum [
        "default"
        "legacy"
      ];
      default = "default";
      description = ''
        Intel OpenCL runtime variant. Use "legacy" for Gen8-Gen11 (e.g. Kaby
        Lake); "default" for Gen12 and newer.
      '';
    };

    nvidia = {
      generation = lib.mkOption {
        type = lib.types.enum [
          "auto"
          "fermi"
          "kepler"
          "maxwell"
          "pascal"
          "volta"
          "turing"
          "ampere"
          "ada-lovelace"
          "blackwell"
        ];
        default = "auto";
        description = ''
          NVIDIA GPU generation. It selects the driver branch and whether the
          open kernel modules are used. activate.sh detects and writes this
          automatically. "auto" assumes Turing or newer.
        '';
      };

      prime = lib.mkOption {
        type = lib.types.bool;
        default = hasNvidia && isLaptop;
        description = ''
          Use PRIME render offload (desktop on the iGPU, games on the dGPU).
          Defaults to true on laptops; set it on a desktop only if the monitor
          is wired to the integrated GPU.
        '';
      };

      nvidiaBusId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = "PCI:1:0:0";
        example = "PCI:1:0:0";
        description = "PCI bus ID of the NVIDIA GPU (lspci -Dnn | grep -i nvidia).";
      };

      intelBusId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = "PCI:0:2:0";
        example = "PCI:0:2:0";
        description = "PCI bus ID of the Intel iGPU, used by PRIME.";
      };

      amdBusId = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "PCI:5:0:0";
        description = "PCI bus ID of the AMD GPU, used by PRIME.";
      };
    };
  };
}
