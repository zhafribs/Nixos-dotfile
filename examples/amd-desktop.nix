# TEMPLATE: AMD CPU + AMD GPU desktop.
# Copy this file to hosts/<name>/default.nix (the example's relative import of
# hardware-configuration.nix then resolves inside the new host directory), or
# run scripts/new-host.sh and copy the imports below into the generated file.

{ config, lib, pkgs, nixos-hardware, ... }:

{
  imports = [
    ./hardware-configuration.nix
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  networking.hostName = "amd-desktop";
  system.stateVersion = "26.11";

  my = {
    username = "zhafrisbs";
    gaming.enable = true;
  };
}
