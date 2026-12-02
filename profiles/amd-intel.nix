# AMD CPU + Intel GPU — desktop.
# AMD CPU with an Intel Arc GPU.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh amd-intel
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-intel
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "amd";
    gpu = "intel";
    formFactor = "desktop";
  };
}
