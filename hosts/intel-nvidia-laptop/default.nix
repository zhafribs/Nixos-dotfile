# HP OMEN 15-ce0xx
# CPU: Intel Core i7-7700HQ (Kaby Lake)
# GPU: Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus, no MUX)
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
  system.stateVersion = "26.11";

  my = {
    username = "zhafrisbs";
    userDescription = "Zhafri Syazwi Bin Sukri";
    timeZone = "Asia/Kuala_Lumpur";
    keyboardLayout = "us";
    gaming.enable = true;

    # Kaby Lake: Intel's legacy OpenCL runtime.
    hardware.intelComputeRuntime = "legacy";
  };

  # Kaby Lake i915 tuning (from nixos-hardware's kaby-lake profile).
  boot.kernelParams = [
    "i915.enable_guc=2"
    "i915.enable_fbc=1"
    "i915.enable_psr=2"
  ];
}
