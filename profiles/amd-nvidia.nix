# AMD CPU + NVIDIA GPU — desktop.
# AMD CPU with an NVIDIA GPU (NVIDIA drives the display).
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh amd-nvidia
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "amd";
    gpu = "nvidia";
    formFactor = "desktop";
  };
}
