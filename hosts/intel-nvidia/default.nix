# MSI home desktop
# CPU: Intel Core i5-12400F (Alder Lake, no iGPU)
# GPU: NVIDIA GeForce RTX 4060 (AD107, Ada Lovelace, 8 GB)
#
# Identity comes from ../../local.nix. Edit that once for every host.
{
  config,
  lib,
  pkgs,
  local,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = local.hostName;
  system.stateVersion = "26.05";
  system.nixos.tags = ["Zen"];

  my = {
    kernel = "zen";
    gaming.enable = true;
  };

  # Boot-menu fallback: the normal newest kernel.
  specialisation.Stable.configuration = {
    system.nixos.tags = lib.mkForce ["Stable"];
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_latest;
  };

  # Limine always labels the base entry "Default"; this gives Zen a literal
  # entry name. It uses the same kernel as the base, so nothing extra builds.
  specialisation.Zen.configuration = {
    system.nixos.tags = lib.mkForce ["Zen"];
    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_zen;
  };
}
