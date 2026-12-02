# AMD CPU + Intel GPU — laptop.
# AMD CPU with an Intel dGPU; AMD iGPU is detected too.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh amd-intel-laptop
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-intel
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "amd";
    gpu = "intel";
    formFactor = "laptop";
  };
}
