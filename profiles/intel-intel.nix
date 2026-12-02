# Intel CPU + Intel GPU — desktop.
# Intel CPU with an Intel iGPU (or Intel Arc).
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh intel-intel
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-intel
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "intel";
    gpu = "intel";
    formFactor = "desktop";
  };
}
