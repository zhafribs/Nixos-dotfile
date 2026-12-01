# TEMPLATE: AMD APU + NVIDIA dGPU laptop (hybrid, PRIME offload).
# Copy to hosts/<name>/default.nix and replace the bus IDs with the ones from
# `lspci -d 10de: -d 1002:` (NVIDIA = vendor 10de, AMD = vendor 1002).

{ config, lib, pkgs, nixos-hardware, ... }:

{
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-nvidia
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  networking.hostName = "amd-nvidia-laptop";
  system.stateVersion = "26.11";

  my = {
    username = "zhafrisbs";
    gaming.enable = true;
  };

  hardware.nvidia.prime = {
    offload = {
      enable = true;
      enableOffloadCmd = true;
    };
    nvidiaBusId = "PCI:1:0:0";
    amdgpuBusId = "PCI:5:0:0";
  };

  hardware.nvidia.open = true; # Turing or newer; use false + legacy_580 for Pascal
}
