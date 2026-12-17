# NVIDIA driver selection, PRIME, power management, and Wayland workarounds.
{
  config,
  lib,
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
in {
  config = {
    # NVIDIA Wayland compositors can stall on free-buffer reuse. Limit the
    # reuse pool for Niri and Umbriel on NVIDIA-primary systems (from
    # Spike-dotfiles).
    environment.etc = lib.mkIf (hasNvidia && !cfg.nvidia.prime) {
      "nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = ''
        {
          "rules": [
            {
              "pattern": { "feature": "procname", "matches": "niri" },
              "profile": "Limit Free Buffer Pool On Wayland Compositors"
            },
            {
              "pattern": { "feature": "procname", "matches": "umbriel" },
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
