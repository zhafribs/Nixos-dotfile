# MSI home desktop
# CPU: Intel Core i5-12400F (Alder Lake, no iGPU)
# GPU: NVIDIA GeForce RTX 4060 (AD107, Ada Lovelace, 8 GB)
#
# The hardware mix lives in profile.nix, which activate.sh regenerates from
# this machine's detection. Edit user preferences here.

{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = "nixos";
  system.stateVersion = "26.05";

  my = {
    username = "zhafrisbs";
    userDescription = "Zhafri Syazwi bin Sukri";
    timeZone = "Asia/Kuala_Lumpur";
    keyboardLayout = "us";
    kernel = "latest";
    gaming.enable = true;
  };

  # CachyOS lives on the same SSD: partition 1 is its ESP, partition 2 is its
  # btrfs root. Chainload CachyOS's own Limine so its kernels and snapshots stay
  # managed by CachyOS.
  boot.loader.limine.extraEntries = ''
    /CachyOS
        comment: CachyOS Limine on partition 1 of this disk
        protocol: efi
        path: boot(1):/EFI/limine/limine_x64.efi
  '';
}
