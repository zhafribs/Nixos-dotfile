# AMD CPU + AMD GPU — desktop.
# AMD CPU + AMD GPU/APU.
#
# Selected automatically by activate.sh, or explicitly:
#   bash ~/nixos-btw/activate.sh amd-amd
{ nixos-hardware, ... }:

{
  imports = [
    nixos-hardware.nixosModules.common-cpu-amd
    nixos-hardware.nixosModules.common-gpu-amd
    nixos-hardware.nixosModules.common-pc
    nixos-hardware.nixosModules.common-pc-ssd
  ];

  my.hardware = {
    cpu = "amd";
    gpu = "amd";
    formFactor = "desktop";
  };
}
