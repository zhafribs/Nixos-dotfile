# HP OMEN 15-ce0xx
# CPU: Intel Core i7-7700HQ (Kaby Lake)
# GPU: Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus, no MUX)

{ config, lib, pkgs, nixos-hardware, ... }:

{
  imports = [
    ./hardware-configuration.nix

    # nixos-hardware profiles for this exact machine family:
    nixos-hardware.nixosModules.omen-15-ce002ns

    # Adds PRIME render offload (and the `nvidia-offload` command) on top of
    # the Pascal profile (which selects the legacy_580 driver, open = false).
    nixos-hardware.nixosModules.common-gpu-nvidia
  ];

  networking.hostName = "nixos";
  system.stateVersion = "26.11";

  my = {
    username = "zhafrisbs";
    userDescription = "Zhafri Syazwi Bin Sukri";
    timeZone = "Asia/Kuala_Lumpur";
    keyboardLayout = "us";
    gaming.enable = true;
  };

  # Internal panel is wired to the Intel iGPU, so use render offload:
  # desktop on Intel, games on the GTX 1050.
  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    nvidiaBusId = "PCI:1:0:0";
    intelBusId = "PCI:0:2:0";
  };

  # Pascal has no GSP firmware; runtime power management is supported.
  hardware.nvidia.gsp.enable = false;
  hardware.nvidia.powerManagement.enable = true;

  # The Kaby Lake profile installs intel-media-driver; select it for VA-API.
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
}
