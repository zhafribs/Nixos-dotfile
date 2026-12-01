# TEMPLATE: Intel CPU + NVIDIA GPU, no integrated GPU (desktop / NVIDIA-only).
# Copy to hosts/<name>/default.nix.
#
# Driver choice:
#   * RTX 20xx / GTX 16xx (Turing) and newer: open = true  (open kernel modules)
#   * GTX 10xx (Pascal) and older:            open = false + legacy_580 branch
# Check `lspci | grep -i nvidia` and the NVIDIA driver table if unsure.

{ config, lib, pkgs, nixos-hardware, ... }:

{
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.common-cpu-intel
    nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  networking.hostName = "nvidia-desktop";
  system.stateVersion = "26.11";

  my = {
    username = "zhafrisbs";
    gaming.enable = true;
  };

  # Turing or newer:
  hardware.nvidia.open = true;

  # Pascal or older instead:
  # hardware.nvidia.open = false;
  # hardware.nvidia.package = lib.mkForce config.boot.kernelPackages.nvidiaPackages.legacy_580;
}
