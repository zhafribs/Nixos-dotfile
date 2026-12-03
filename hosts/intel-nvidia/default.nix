# MSI home desktop
# CPU: Intel Core i5-12400F (Alder Lake, no iGPU)
# GPU: NVIDIA GeForce RTX 4060 (AD107, Ada Lovelace, 8 GB)
#
# Identity comes from ../../local.nix. Edit that once for every host.
{local, ...}: {
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = local.hostName;
  system.stateVersion = "26.05";

  # Kernel policy is automatic: desktop + Ada -> performance (Zen/Stable/LTS).
  my = {
    gaming.enable = true;
  };
}
