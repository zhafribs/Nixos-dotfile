# AMD CPU + NVIDIA GPU — laptop.
# AMD APU/iGPU + NVIDIA dGPU, PRIME render offload.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh amd-nvidia-laptop
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-gpu-nvidia
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "amd";
    gpu = "nvidia";
    formFactor = "laptop";
  };
}
