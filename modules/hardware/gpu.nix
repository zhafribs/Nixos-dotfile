# Mesa, VA-API, Vulkan, and Intel/AMD media packages.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.hardware;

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
  };
}
