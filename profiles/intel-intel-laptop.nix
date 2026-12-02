# Intel CPU + Intel GPU — laptop.
# Intel CPU + Intel iGPU only.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh intel-intel-laptop
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-intel
    nixos-hardware.nixosModules.common-pc-laptop
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "intel";
    gpu = "intel";
    formFactor = "laptop";
  };
}
