# Hardware abstraction: CPU vendor, GPU vendor(s) and form factor.
#
# Hosts should NOT hand-pick nixos-hardware profiles. Instead they import one
# file from ../profiles (e.g. profiles/intel-nvidia-laptop.nix) and, when
# needed, override a single option here:
#
#   my.hardware.nvidia.generation = "pascal";
#   my.hardware.nvidia.nvidiaBusId = "PCI:1:0:0";
#
# Everything is conditional, so a machine without an NVIDIA card never gets
# NVIDIA drivers, a desktop never gets laptop services, and an Intel CPU with
# no iGPU does not pull in Intel GPU packages.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.hardware;

  isLaptop = cfg.formFactor == "laptop";
  hasNvidia = cfg.gpu == "nvidia";

  # Older NVIDIA branches. legacy_580 is the last branch that supports
  # Maxwell / Pascal / Volta; Kepler needs 470 and Fermi needs 390.
  nvidiaLegacyPackages = {
    fermi = "legacy_390";
    kepler = "legacy_470";
    maxwell = "legacy_580";
    pascal = "legacy_580";
    volta = "legacy_580";
  };
  nvidiaIsLegacy = builtins.elem cfg.nvidia.generation (builtins.attrNames nvidiaLegacyPackages);
  # "auto" means detection did not run; assume a current (Turing or newer) GPU.
  nvidiaIsModern = cfg.nvidia.generation == "auto" || !nvidiaIsLegacy;

  nvidiaPackage =
    if cfg.nvidia.generation == "auto"
    then config.boot.kernelPackages.nvidiaPackages.production
    else if nvidiaIsLegacy
    then config.boot.kernelPackages.nvidiaPackages.${nvidiaLegacyPackages.${cfg.nvidia.generation}}
    else config.boot.kernelPackages.nvidiaPackages.production;

  # Intel iGPU support for profiles that deliberately import the CPU-only
  # module (hybrid Intel + NVIDIA/AMD machines). The nixos-hardware
  # "common-cpu-intel" profile would install this unconditionally; doing it
  # here keeps i5-12400F-style machines (no iGPU) free of Intel GPU packages.
  intelGpuPackages = with pkgs; [
    intel-media-driver
    (
      if cfg.intelComputeRuntime == "legacy"
      then intel-compute-runtime-legacy1
      else intel-compute-runtime
    )
    vpl-gpu-rt
    intel-vaapi-driver
  ];
  intelGpuPackages32 = with pkgs; [
    pkgsi686Linux.intel-media-driver
    pkgsi686Linux.intel-vaapi-driver
  ];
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

  config = {
    # Mesa / VA-API / Vulkan for every machine that has a GPU.
    hardware.graphics = lib.mkIf (cfg.gpu != "none" || cfg.intelIgpu || cfg.amdIgpu) {
      enable = true;
      enable32Bit = true;

      # Hybrid Intel profiles import common-cpu-intel-cpu-only, so add the
      # Intel media stack here only when an Intel iGPU actually exists.
      extraPackages = lib.optionals (cfg.intelIgpu && cfg.gpu != "intel") intelGpuPackages;
      extraPackages32 = lib.optionals (cfg.intelIgpu && cfg.gpu != "intel") intelGpuPackages32;
    };

    boot.initrd.kernelModules = lib.optional (cfg.intelIgpu && cfg.gpu != "intel") "i915";

    # Intel VA-API (only when an Intel GPU exists). Override
    # my.hardware.intelVaapiDriver = null on very old hardware.
    environment.sessionVariables.LIBVA_DRIVER_NAME =
      lib.mkIf (
        cfg.intelIgpu && cfg.intelVaapiDriver != null
      )
      cfg.intelVaapiDriver;

    # NVIDIA Wayland compositors can stall on free-buffer reuse. Limit the
    # reuse pool for niri on NVIDIA-primary systems (from Spike-dotfiles).
    environment.etc = lib.mkIf (hasNvidia && !cfg.nvidia.prime) {
      "nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = ''
        {
          "rules": [
            {
              "pattern": { "feature": "procname", "matches": "niri" },
              "profile": "Limit Free Buffer Pool On Wayland Compositors"
            }
          ],
          "profiles": [
            {
              "name": "Limit Free Buffer Pool On Wayland Compositors",
              "settings": [
                { "key": "GLVidHeapReuseRatio", "value": 0 }
              ]
            }
          ]
        }
      '';
    };

    hardware.nvidia = lib.mkIf hasNvidia {
      modesetting.enable = true;

      # Driver branch + open/closed modules are chosen from the generation.
      package = lib.mkDefault nvidiaPackage;
      open = lib.mkDefault nvidiaIsModern;
      gsp.enable = lib.mkDefault nvidiaIsModern;

      # Laptops suspend/resume better with runtime power management.
      # Fine-grained PM needs Turing or newer.
      powerManagement.enable = lib.mkDefault isLaptop;
      powerManagement.finegrained = lib.mkDefault (isLaptop && nvidiaIsModern && cfg.nvidia.prime);

      # Always define the PRIME block so a MUX laptop can opt out with
      # my.hardware.nvidia.prime = false even though its profile imports the
      # PRIME-capable nixos-hardware module.
      prime = {
        offload = {
          enable = lib.mkForce cfg.nvidia.prime;
          enableOffloadCmd = lib.mkForce cfg.nvidia.prime;
        };
        nvidiaBusId = lib.mkIf cfg.nvidia.prime cfg.nvidia.nvidiaBusId;
        intelBusId = lib.mkIf (cfg.nvidia.prime && cfg.intelIgpu) cfg.nvidia.intelBusId;
        amdgpuBusId = lib.mkIf (cfg.nvidia.prime && cfg.amdIgpu) cfg.nvidia.amdBusId;
      };
    };

    assertions = [
      {
        assertion = !(hasNvidia && cfg.nvidia.prime) || cfg.nvidia.nvidiaBusId != null;
        message = "my.hardware.nvidia.prime is enabled but my.hardware.nvidia.nvidiaBusId is null.";
      }
      {
        assertion = !(hasNvidia && cfg.nvidia.prime && cfg.intelIgpu) || cfg.nvidia.intelBusId != null;
        message = "PRIME with an Intel iGPU needs my.hardware.nvidia.intelBusId (e.g. PCI:0:2:0).";
      }
      {
        assertion = !(hasNvidia && cfg.nvidia.prime && cfg.amdIgpu) || cfg.nvidia.amdBusId != null;
        message = "PRIME with an AMD GPU needs my.hardware.nvidia.amdBusId (e.g. PCI:5:0:0).";
      }
      {
        assertion = !(hasNvidia && cfg.nvidia.prime) || cfg.intelIgpu || cfg.amdIgpu;
        message = "PRIME render offload needs an integrated GPU (set intelIgpu or amdIgpu).";
      }
    ];
  };
}
