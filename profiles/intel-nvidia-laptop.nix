# Intel CPU + NVIDIA GPU — laptop.
# Intel iGPU + NVIDIA dGPU, PRIME render offload.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh intel-nvidia-laptop
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-intel-cpu-only
    nixos-hardware.nixosModules.common-gpu-nvidia
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "intel";
    gpu = "nvidia";
    formFactor = "laptop";
  };
}
