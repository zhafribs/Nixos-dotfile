# HP OMEN 15-ce0xx
# CPU: Intel Core i7-7700HQ (Kaby Lake)
# GPU: Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus, no MUX)
#
# Username comes from ../../local.nix; the hostname is per host.
{
  config,
  lib,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ./profile.nix
  ];

  networking.hostName = "nixos-work";
  system.stateVersion = "26.11";

  my = {
    gaming.enable = true;

    # Kaby Lake: Intel's legacy OpenCL runtime.
    hardware.intelComputeRuntime = "legacy";

    # GTX 1050 is Pascal: 580 is the last proprietary branch and nvidia-open
    # does not support it. Pin the generation so a regenerated profile or a
    # failed probe ("auto") cannot select the open modules or a newer branch.
    hardware.nvidia.generation = lib.mkForce "pascal";
  };

  # Experiment: try the open kernel modules on Pascal. Open requires GSP,
  # which Pascal lacks, so expect the module to fail at load; the system
  # still boots on the Intel iGPU. Revert these two lines if nvidia-smi dies.
  hardware.nvidia.open = lib.mkForce true;
  hardware.nvidia.gsp.enable = lib.mkForce true;

  # Kaby Lake i915 tuning (from nixos-hardware's kaby-lake profile).
  boot.kernelParams = [
    "i915.enable_guc=2"
    "i915.enable_fbc=1"
    "i915.enable_psr=2"
  ];

  # Avahi is this host's mDNS responder; stop systemd-resolved from running
  # a second one (Avahi logs a warning about the duplicate stack).
  services.resolved.settings.Resolve.MulticastDNS = false;

  # Stale systemd-boot entries left on the ESP make systemd-logind warn about
  # invalid version strings on every boot. Limine boots from limine.conf, so
  # drop only the NixOS systemd-boot entries when Limine is the active loader.
  system.activationScripts.cleanStaleSystemdBootEntries = ''
    if [ "${config.my.boot.loader}" = "limine" ]; then
      rm -f /boot/loader/entries/nixos-*.conf
    fi
  '';
}
