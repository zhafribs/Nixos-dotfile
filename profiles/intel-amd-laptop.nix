# Intel CPU + AMD GPU — laptop.
# Intel CPU with an AMD dGPU; Intel iGPU is detected too.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh intel-amd-laptop
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-intel-cpu-only
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "intel";
    gpu = "amd";
    formFactor = "laptop";
  };
}
