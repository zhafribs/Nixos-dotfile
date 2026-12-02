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
  # managed by CachyOS. The GUID is the GPT partition UUID of CachyOS's ESP, so
  # the entry keeps working if the partition number changes.
  boot.loader.limine.extraEntries = ''
    /CachyOS
        comment: CachyOS Limine on the shared SSD
        protocol: efi
        path: guid(00f205df-5a40-465b-b602-66482328f08b):/EFI/limine/limine_x64.efi
  '';
}
