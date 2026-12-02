# Intel CPU + NVIDIA GPU — desktop.
# Intel CPU with an NVIDIA GPU (NVIDIA drives the display).
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh intel-nvidia
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-intel-cpu-only
    nixos-hardware.nixosModules.common-gpu-nvidia-nonprime
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "intel";
    gpu = "nvidia";
    formFactor = "desktop";
  };
}
