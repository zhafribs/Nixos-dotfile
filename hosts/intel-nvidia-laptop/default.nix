# HP OMEN 15-ce0xx
# CPU: Intel Core i7-7700HQ (Kaby Lake)
# GPU: Intel HD 630 + NVIDIA GTX 1050 Mobile (Pascal, Optimus, no MUX)
#
# Username comes from ../../local.nix; the hostname is per host.
{config, ...}: {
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
  };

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
    if [ "${config.my.boot.loader}" = "limine" ] && [ -e /boot/limine.conf ]; then
      rm -f /boot/loader/entries/nixos-*.conf
    fi
  '';
}
